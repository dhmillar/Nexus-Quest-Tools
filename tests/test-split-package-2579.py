"""Small synthetic ZIPs only: never discover or build a real NQT checkout."""
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

SCRIPT = Path(__file__).resolve().parents[1] / "release-gate/package.py"
spec = importlib.util.spec_from_file_location("nqt_package", SCRIPT)
pkg = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pkg)
V = "1.5.9999"

class PackageTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name) / "source"
        self.root.mkdir()
        self.gatedir = self.root / "release-gate"
        self.gatedir.mkdir()
        self.out = Path(self.tmp.name) / "output"
        self.out.mkdir()

    def tearDown(self):
        self.tmp.cleanup()

    def cli(self, *args, ok=True):
        env = dict(os.environ, RUNNER_TEMP=str(self.out))
        p = subprocess.run([sys.executable, str(SCRIPT), "--root", str(self.root), *map(str,args)],
                           text=True, capture_output=True, env=env)
        if ok:
            self.assertEqual(p.returncode,0,p.stderr)
        else:
            self.assertNotEqual(p.returncode,0,p.stdout)
        return p

    def put(self, name, data):
        p = self.root / name
        p.parent.mkdir(parents=True,exist_ok=True)
        p.write_bytes(data.encode() if isinstance(data,str) else data)
        return p

    def gate(self, obj):
        self.put("release-gate/verified.json",pkg.json_bytes(obj))

    def addon(self, folder, meta=()):
        lines=[f"## Interface: {pkg.INTERFACE}",f"## Version: {V}",f"## Title: {folder}",*meta,"Main.lua"]
        self.put(f"{folder}/{folder}.toc","\n".join(lines)+"\n")
        self.put(f"{folder}/Main.lua",f"-- {folder}\n")

    def legacy(self):
        self.addon("NQT",["## SavedVariables: AutoTrackDB","## SavedVariablesPerCharacter: AutoTrackCharDB"])
        names=sorted(p.relative_to(self.root).as_posix() for p in (self.root/"NQT").rglob("*") if p.is_file())
        old=Path(self.tmp.name)/"legacy-expect.zip"
        # Verbatim previous release-gate ZIP construction.
        with ZipFile(old,"w") as z:
            for name in names:
                z.writestr(ZipInfo(name),(self.root/name).read_bytes(),compress_type=ZIP_DEFLATED,compresslevel=3)
        self.gate({"version":V,"sha256":hashlib.sha256(old.read_bytes()).hexdigest(),"files":len(names)})
        return old

    def split_files(self):
        self.addon("NQT",["## RequiredDep: NQT_Database",
            "## SavedVariables: AutoTrackDB","## SavedVariablesPerCharacter: AutoTrackCharDB"])
        self.addon("NQT_Database")
        self.addon("NQT_Terrain",["## RequiredDep: NQT","## LoadOnDemand: 1"])
        self.put("NQT_Database/ClassicDB.LICENSE.md","fixture text")
        self.put("NQT_Terrain/RouteData.License.txt","fixture text")
        self.put("NQT_Terrain/RouteData.Notice.md","fixture text")
        self.put("NQT/media/Icon.tga",b"fixture only")

    def split(self):
        self.split_files()
        inventory=self.cli("--inventory",self.gatedir/"manifests","--version",V)
        gate=json.loads(inventory.stdout)
        self.assertEqual(gate["schema"],2)
        self.assertFalse(list(self.out.glob("*.zip")))
        names=pkg.checked_walk(self.root,pkg.SPLIT)
        old=Path(self.tmp.name)/"split-expect.zip"
        pkg.write_zip(self.root,names,old)
        gate["sha256"]=pkg.hash_file(old)[0]
        gate["curseforge"]=True  # first split full sync uses existing project
        self.gate(gate)
        return old,gate

    def test_legacy_exact_archive_bytes_and_existing_asset(self):
        old=self.legacy()
        self.assertEqual(self.cli("--folders").stdout.strip(),"NQT")
        p=Path(self.cli().stdout.strip())
        self.assertEqual(p.read_bytes(),old.read_bytes())
        self.cli("--verify-archive",p)
        self.assertEqual(Path(self.cli().stdout.strip()),p)

    def test_split_exact_three_folders_and_per_file_content(self):
        old,gate=self.split()
        self.assertEqual(self.cli("--folders").stdout.splitlines(),list(pkg.SPLIT))
        self.cli("--check-gate")
        p=Path(self.cli().stdout.strip())
        self.assertEqual(p.read_bytes(),old.read_bytes())
        self.cli("--verify-archive",p)
        with ZipFile(p) as z:
            self.assertEqual(z.namelist(),sorted(z.namelist()))
            self.assertEqual({n.split("/")[0] for n in z.namelist()},set(pkg.SPLIT))
        self.assertEqual(gate["files"],sum(v["files"] for v in gate["addons"].values()))
        self.assertIs(pkg.read_gate(self.root)[0]["curseforge"],True)

    def test_changed_same_size_and_stale_extra_file_refuse(self):
        self.split()
        main=self.root/"NQT_Database/Main.lua"
        old=main.read_bytes()
        main.write_bytes(b"X"+old[1:])
        self.cli(ok=False)
        main.write_bytes(old)
        self.put("NQT/OldTerrain.lua","stale")
        self.cli(ok=False)
        self.assertFalse(list(self.out.glob("*.zip")))

    def test_missing_wrong_case_symlink_and_alternate_toc(self):
        self.split()
        p=self.root/"NQT_Terrain/Main.lua"
        p.rename(p.with_name("main.lua"))
        self.cli(ok=False)
        p.with_name("main.lua").rename(p)
        self.put("NQT/NQT_Extra.toc","fixture")
        self.cli(ok=False)
        (self.root/"NQT/NQT_Extra.toc").unlink()
        target=Path(self.tmp.name)/"outside"
        target.write_text("x")
        (self.root/"NQT_Terrain/escape").symlink_to(target)
        self.cli(ok=False)

    def test_toc_wrong_interface_lod_dependencies_sv_and_namespace(self):
        for name,old,new in [
            ("NQT_Terrain/NQT_Terrain.toc","LoadOnDemand: 1","LoadOnDemand: 0"),
            ("NQT_Terrain/NQT_Terrain.toc","RequiredDep: NQT","RequiredDep: NQT_Database"),
            ("NQT/NQT.toc","RequiredDep: NQT_Database","RequiredDep: NQT_Terrain"),
            ("NQT/NQT.toc","AutoTrackDB","ChangedDB"),
            ("NQT_Database/NQT_Database.toc","## Title: NQT_Database","## Title: NQT_Database\n## AllowAddOnTableAccess: 1"),
            ("NQT_Database/NQT_Database.toc","Interface: 16001","Interface: 12001")]:
            self.split_files()
            p=self.root/name
            p.write_text(p.read_text().replace(old,new))
            self.cli("--inventory",self.gatedir/"manifests","--version",V,ok=False)
        self.split_files()
        p=self.root/"NQT_Database/NQT_Database.toc";p.write_text("## SavedVariables: Wrong\n"+p.read_text())
        self.cli("--inventory",self.gatedir/"manifests","--version",V,ok=False)

    def test_legacy_cannot_omit_existing_companion(self):
        self.legacy()
        self.addon("NQT_Terrain")
        self.cli(ok=False)

    def test_manifest_digest_and_exact_manifest_files(self):
        self.split()
        path=self.gatedir/"manifests/NQT.json"
        raw=path.read_bytes()
        path.write_bytes(raw+b" ")
        self.cli("--check-gate",ok=False)
        path.write_bytes(raw)
        self.put("release-gate/manifests/extra.json","{}")
        self.cli("--folders",ok=False)

    def test_unsafe_archive_even_if_digest_changed_gate(self):
        old,gate=self.split()
        unsafe=Path(self.tmp.name)/"unsafe.zip"
        names=pkg.checked_walk(self.root,pkg.SPLIT)
        with ZipFile(unsafe,"w") as z:
            for name in names:
                bad="NQT/../SavedVariables/AutoTrackDB.lua" if name=="NQT/Main.lua" else name
                z.writestr(bad,(self.root/name).read_bytes())
        gate["sha256"]=pkg.hash_file(unsafe)[0]
        self.gate(gate)
        self.cli("--verify-archive",unsafe,ok=False)

    def test_no_overwrite_existing_unverified_output(self):
        self.split()
        p=self.out/f"NexusQuestTools-{V}-forever.zip"
        p.write_bytes(b"prior unrelated asset")
        self.cli(ok=False)
        self.assertEqual(p.read_bytes(),b"prior unrelated asset")

    def test_case_collisions_and_inventory_never_under_runtime(self):
        self.split_files()
        self.put("NQT/media/icon.tga","collision")
        self.cli("--inventory",self.gatedir/"manifests","--version",V,ok=False)
        (self.root/"NQT/media/icon.tga").unlink()
        self.cli("--inventory",self.root/"NQT/manifest-dir","--version",V,ok=False)
        self.assertFalse((self.root/"NQT/manifest-dir").exists())

if __name__=="__main__":
    unittest.main(verbosity=2)
