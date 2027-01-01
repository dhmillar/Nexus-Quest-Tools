"""Synthetic only: no real game directory, client, Windows attach or full ZIP."""
import importlib.util
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

SCRIPTS=Path(__file__).resolve().parents[1]/"release-gate"
sys.path.insert(0,str(SCRIPTS))
import package as pkg
import install_verified as installer

class InstallerTests(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory()
        self.root=Path(self.temp.name)
        self.addons=self.root/"Game/Interface/AddOns"
        self.addons.mkdir(parents=True)
        self.txroot=self.root/"Transactions";self.txroot.mkdir()
        self.unrelated=self.addons/"Unrelated/Keep.lua";self.unrelated.parent.mkdir();self.unrelated.write_text("unrelated")
        self.sv=self.root/"Game/WTF/Account/Fake/SavedVariables/NQT.lua";self.sv.parent.mkdir(parents=True);self.sv.write_text("private sentinel")
    def tearDown(self):self.temp.cleanup()
    def put(self,path,text):
        path.parent.mkdir(parents=True,exist_ok=True);path.write_text(text)
    def package(self,version,split):
        src=self.root/f"source-{version}";src.mkdir()
        folders=pkg.SPLIT if split else pkg.LEGACY
        for folder in folders:
            fields=[f"## Version: {version}","## Interface: 16001",f"## Title: {folder}"]
            if folder=="NQT":
                fields+=["## SavedVariables: AutoTrackDB","## SavedVariablesPerCharacter: AutoTrackCharDB"]
                if split: fields+=["## RequiredDep: NQT_Database"]
            if folder=="NQT_Database":fields+=["## LoadOnDemand: 1"]
            if folder=="NQT_Terrain":fields+=["## RequiredDep: NQT","## LoadOnDemand: 1"]
            self.put(src/folder/(folder+".toc"),"\n".join(fields+["Main.lua"])+"\n")
            self.put(src/folder/"Main.lua",f"-- {version} {folder}\n")
        if split:
            self.put(src/"NQT_Database/ClassicDB.LICENSE.md","fixture")
            self.put(src/"NQT_Terrain/RouteData.License.txt","fixture")
            self.put(src/"NQT_Terrain/RouteData.Notice.md","fixture")
        names=pkg.checked_walk(src,folders)
        archive=self.root/(version+".zip");pkg.write_zip(src,names,archive)
        digest,size=pkg.hash_file(archive)
        gate={"version":version,"sha256":digest,"files":len(names)}
        gate_root=src/"release-gate";gate_root.mkdir()
        if split:
            gate["schema"]=2;gate["addons"]={}
            mdir=gate_root/"manifests";mdir.mkdir()
            for folder in folders:
                m=pkg.make_manifest(src,folder,names);raw=pkg.json_bytes(m)
                (mdir/(folder+".json")).write_bytes(raw)
                gate["addons"][folder]={"files":len(m["files"]),"manifest_sha256":pkg.sha_bytes(raw)}
        raw=pkg.json_bytes(gate);(gate_root/"verified.json").write_bytes(raw)
        manifest=self.root/(version+".manifest.json")
        installer.make_install_manifest(src,pkg.sha_bytes(raw),archive,size,manifest)
        result=installer.read_install_manifest(manifest,pkg.hash_file(manifest)[0])
        return src,archive,result
    def install_original_fixture(self,src,folders):
        for folder in folders:shutil.copytree(src/folder,self.addons/folder)
    def assert_unrelated(self):
        self.assertEqual(self.unrelated.read_text(),"unrelated")
        self.assertEqual(self.sv.read_text(),"private sentinel")
    def prepare(self,old_split=False):
        old_src,_,old=self.package("1.5.2577",old_split)
        _,archive,new=self.package("1.5.2578",True)
        self.install_original_fixture(old_src,old[1])
        return archive,old,new
    def test_first_migration_and_explicit_rollback(self):
        archive,old,new=self.prepare()
        txn=installer.transact(self.addons,self.txroot,archive,old,new)
        installer.verify_tree(self.addons,*new[:3])
        installer.verify_tree(txn/"rollback-original",*old[:3])
        self.assertTrue((txn/"lock-receipt").is_dir())
        self.assertFalse((self.txroot/".nqt-install.lock").exists())
        installer.rollback_completed(self.addons,self.txroot,txn,old,new)
        installer.verify_tree(self.addons,*old[:3])
        installer.verify_tree(txn/"rollback-new",*new[:3])
        self.assert_unrelated()
    def test_repeat_three_folder_update(self):
        archive,old,new=self.prepare(True)
        txn=installer.transact(self.addons,self.txroot,archive,old,new)
        installer.verify_tree(self.addons,*new[:3])
        installer.verify_tree(txn/"rollback-original",*old[:3])
        self.assert_unrelated()
    def test_failed_partial_new_first_migration_preserved_and_rolled_back(self):
        archive,old,new=self.prepare()
        calls=0
        def fail_third(a,b):
            nonlocal calls
            calls+=1
            if calls==3:raise PermissionError("synthetic busy satellite")
            os.rename(a,b)
        with self.assertRaisesRegex(RuntimeError,"original verified/restored"):
            installer.transact(self.addons,self.txroot,archive,old,new,rename=fail_third)
        installer.verify_tree(self.addons,*old[:3])
        txn=next(self.txroot.glob("NQT-install-*"))
        self.assertTrue((txn/"rollback-failed/NQT/Main.lua").is_file())
        self.assertTrue((txn/"stage/NQT_Database/Main.lua").is_file())
        self.assertFalse((self.txroot/".nqt-install.lock").exists())
        self.assert_unrelated()
    def test_failed_old_move_restores_every_changed_folder(self):
        archive,old,new=self.prepare(True)
        calls=0
        def fail_second(a,b):
            nonlocal calls
            calls+=1
            if calls==2:raise PermissionError("synthetic old folder busy")
            os.rename(a,b)
        with self.assertRaisesRegex(RuntimeError,"original verified/restored"):
            installer.transact(self.addons,self.txroot,archive,old,new,rename=fail_second)
        installer.verify_tree(self.addons,*old[:3])
        self.assert_unrelated()
    def test_partial_split_update_rolls_back_all_three(self):
        archive,old,new=self.prepare(True)
        calls=0
        def fail_sixth(a,b):
            nonlocal calls
            calls+=1
            if calls==6:raise PermissionError("synthetic final satellite busy")
            os.rename(a,b)
        with self.assertRaisesRegex(RuntimeError,"original verified/restored"):
            installer.transact(self.addons,self.txroot,archive,old,new,rename=fail_sixth)
        installer.verify_tree(self.addons,*old[:3])
        txn=next(self.txroot.glob("NQT-install-*"))
        self.assertEqual({x.name for x in (txn/"rollback-failed").iterdir()},{"NQT","NQT_Database"})
        self.assert_unrelated()
    def test_unexpected_satellite_and_stale_extra_directory_refuse_before_moves(self):
        archive,old,new=self.prepare()
        (self.addons/"NQT_Terrain").mkdir()
        with self.assertRaisesRegex(ValueError,"Unexpected/missing managed"):
            installer.transact(self.addons,self.txroot,archive,old,new)
        self.assertFalse(list(self.txroot.iterdir()))
        (self.addons/"NQT_Terrain").rmdir()
        (self.addons/"NQT/stale-empty").mkdir()
        with self.assertRaisesRegex(ValueError,"Unexpected directory"):
            installer.transact(self.addons,self.txroot,archive,old,new)
        self.assertFalse(list(self.txroot.iterdir()))
        self.assert_unrelated()
    def test_manifest_and_archive_tamper_no_move(self):
        archive,old,new=self.prepare()
        m=self.root/"1.5.2577.manifest.json";raw=m.read_bytes();m.write_bytes(raw+b" ")
        with self.assertRaisesRegex(ValueError,"Pinned manifest digest mismatch"):
            installer.read_install_manifest(m,pkg.sha_bytes(raw))
        archive.write_bytes(archive.read_bytes()+b"x")
        with self.assertRaisesRegex(ValueError,"Sealed ZIP size mismatch"):
            installer.transact(self.addons,self.txroot,archive,old,new)
        self.assertFalse(list(self.txroot.iterdir()))
        installer.verify_tree(self.addons,*old[:3])
    def test_symlink_wrong_case_and_inside_interface_staging_refused(self):
        archive,old,new=self.prepare()
        main=self.addons/"NQT/Main.lua";copy=self.root/"external-copy";copy.write_bytes(main.read_bytes())
        main.unlink();main.symlink_to(copy)
        with self.assertRaisesRegex(ValueError,"Reparse/symlink"):
            installer.transact(self.addons,self.txroot,archive,old,new)
        main.unlink();main.write_bytes(copy.read_bytes())
        target=self.root/"Game/Interface/Stage";target.mkdir()
        with self.assertRaisesRegex(ValueError,"outside Interface/AddOns"):
            installer.transact(self.addons,target,archive,old,new)
        self.addons.joinpath("NQT").rename(self.addons/"nqt")
        with self.assertRaisesRegex(ValueError,"Wrong-case"):
            installer.transact(self.addons,self.txroot,archive,old,new)
        self.assertFalse(list(self.txroot.iterdir()))
        self.assert_unrelated()
    def test_unresolved_lock_never_moves_anything(self):
        archive,old,new=self.prepare()
        (self.txroot/".nqt-install.lock").mkdir()
        with self.assertRaises(FileExistsError):
            installer.transact(self.addons,self.txroot,archive,old,new)
        installer.verify_tree(self.addons,*old[:3])
        self.assert_unrelated()
    def test_actual_cli_preflight_install_rollback(self):
        archive,old,new=self.prepare()
        old_path=self.root/"1.5.2577.manifest.json";new_path=self.root/"1.5.2578.manifest.json"
        common=["--addons",str(self.addons),"--transaction-root",str(self.txroot),
                "--old-manifest",str(old_path),"--old-manifest-sha256",pkg.hash_file(old_path)[0],
                "--new-manifest",str(new_path),"--new-manifest-sha256",pkg.hash_file(new_path)[0]]
        def run(command,*extra):
            p=subprocess.run([sys.executable,str(SCRIPTS/"install_verified.py"),command,*common,*extra],
                             text=True,capture_output=True)
            self.assertEqual(p.returncode,0,p.stderr)
            return p.stdout
        self.assertIn("no runtime writes",run("preflight","--archive",str(archive)))
        self.assertFalse(list(self.txroot.iterdir()))
        self.assertIn("installed and verified",run("install","--archive",str(archive)))
        installer.verify_tree(self.addons,*new[:3])
        txn=next(self.txroot.glob("NQT-install-*"))
        self.assertIn("restored and verified",run("rollback","--transaction",str(txn)))
        installer.verify_tree(self.addons,*old[:3])
        self.assert_unrelated()

    def test_destination_wrong_root_and_forbidden_paths_refused(self):
        archive,old,new=self.prepare()
        with self.assertRaisesRegex(ValueError,"WTF/SavedVariables"):
            installer.absolute_safe(self.sv,directory=False)
        with self.assertRaisesRegex(ValueError,"exact Interface/AddOns"):
            installer.transact(self.root/"Game",self.txroot,archive,old,new)
        self.assert_unrelated()

if __name__=="__main__":
    unittest.main(verbosity=2)
