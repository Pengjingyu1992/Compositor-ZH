import unittest
from pathlib import Path
import tempfile
import json
from compositor_desktop_release import load_request, run_matches, PLATFORMS, REPO, audit_directory, sha

SOURCE = "1"*40
VERSION = "0.4.0-alpha.2"

class DesktopReleaseTest(unittest.TestCase):
    def test_requires_distinct_runs(self):
        req={"version":VERSION,"source_sha":SOURCE,"runs":{"windows":12,"linux":13}}
        self.assertEqual(load_request(req)[1],SOURCE)
        req["runs"]["linux"]=12
        with self.assertRaises(ValueError):
            load_request(req)

    def test_rejects_forks_and_unverified_runs(self):
        path=PLATFORMS["windows"][0]
        run={"id":12,"head_sha":SOURCE,"head_branch":"main","event":"push","status":"completed","conclusion":"success",
             "head_repository":{"full_name":REPO},"path":path}
        self.assertTrue(run_matches(run,12,SOURCE,path))
        self.assertTrue(run_matches({**run,"head_branch":"desktop-candidate-"+VERSION},12,SOURCE,path,"desktop-candidate-"+VERSION))
        for changes in ({"head_repository":{"full_name":"other/fork"}},{"event":"pull_request"},{"conclusion":"failure"},{"head_sha":"9"*40}):
            self.assertFalse(run_matches({**run,**changes},12,SOURCE,path))

    def test_rejects_checksum_path_escape(self):
        with tempfile.TemporaryDirectory() as folder:
            f=Path(folder)
            (f/"PACKAGE-REVIEW.json").write_text(json.dumps({"sourceCommit":SOURCE,"privatePatternMatches":0,"artifacts":[]}))
            (f/"SHA256SUMS.txt").write_text("0"*64+"  ../asset.deb\n")
            with self.assertRaises(ValueError):
                audit_directory(f,"linux",SOURCE,VERSION)

    def test_linux_checks_both_payloads(self):
        with tempfile.TemporaryDirectory() as folder:
            f=Path(folder)
            files=[f/f"Compositor-Linux-{VERSION}-x64.{e}" for e in ["deb","AppImage","tar.gz"]]
            for x in files:x.write_bytes(x.name.encode())
            (f/"PACKAGE-REVIEW.json").write_text(json.dumps({"sourceCommit":SOURCE,"privatePatternMatches":0,"artifacts":[x.name for x in files]}))
            (f/"SHA256SUMS.txt").write_text("".join(f"{sha(x)}  {x.name}\n" for x in files))
            self.assertEqual(len(audit_directory(f,"linux",SOURCE,VERSION)[0]),3)
            files[0].write_bytes(b"not verified")
            with self.assertRaises(ValueError):
                audit_directory(f,"linux",SOURCE,VERSION)
