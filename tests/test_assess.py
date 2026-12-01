import re, subprocess, sys, tempfile, unittest
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
IDS = sorted(p.name for p in (ROOT / "tasks").iterdir() if p.is_dir())

class Structure(unittest.TestCase):
    def test_ten_tasks_each_complete(self):
        self.assertEqual(len(IDS), 10)
        for i in IDS:
            for f in (f"tasks/{i}/TASK.md", f"tasks/{i}/given.sql", f"tasks/{i}/required.txt", f"facilitator/{i}/reference.sql", f"facilitator/{i}/hidden_test.sql", f"facilitator/{i}/notes.md"):
                self.assertTrue((ROOT / f).exists(), f)
    def test_task_briefs_state_a_time_box_and_rules(self):
        for i in IDS:
            t = (ROOT / f"tasks/{i}/TASK.md").read_text()
            self.assertRegex(t, r"\*\*Time box:\*\* \d+ minutes"); self.assertIn("Synthetic data only", t)
    def test_given_sql_is_synthetic_and_names_its_schema(self):
        for i in IDS:
            g = (ROOT / f"tasks/{i}/given.sql").read_text()
            self.assertIn(f"create schema a{i[1:]}", g)
            self.assertIsNone(re.search(r"@(?!example\.)[a-z0-9-]+\.[a-z]{2,}", g))

class PackLeak(unittest.TestCase):
    def test_candidate_pack_contains_no_facilitator_material(self):
        with tempfile.TemporaryDirectory() as d:
            r = subprocess.run([sys.executable, "-I", str(ROOT / "scripts/make_candidate_pack.py"), "all", "c01-test", d], capture_output=True, text=True)
            self.assertEqual(r.returncode, 0, r.stderr)
            pack = Path(d) / "DTS-ASSESS-c01-test"
            files = [p for p in pack.rglob("*") if p.is_file()]
            names = " ".join(str(p.relative_to(pack)) for p in files)
            for banned in ("facilitator", "reference", "hidden", "playbook", "rubric", "RUBRIC", "notes.md", "grade.sh", "verify_reference"):
                self.assertNotIn(banned, names, banned)
            # no line of any reference solution or hidden test appears in the pack
            secret_lines = set()
            for i in IDS:
                for f in ("reference.sql", "hidden_test.sql"):
                    for line in (ROOT / "facilitator" / i / f).read_text().splitlines():
                        s = line.strip()
                        if len(s) > 60: secret_lines.add(s)
            blob = "\n".join(p.read_text(errors="ignore") for p in files)
            leaked = [s for s in secret_lines if s in blob]
            self.assertEqual(leaked, [], leaked[:2])
            self.assertEqual(len(list((pack / "solution").glob("*.sql"))), 10)
    def test_pack_refuses_overwrite_and_bad_slug(self):
        with tempfile.TemporaryDirectory() as d:
            self.assertNotEqual(subprocess.run([sys.executable, "-I", str(ROOT / "scripts/make_candidate_pack.py"), "A01", "Jane Doe", d], capture_output=True).returncode, 0)
            subprocess.run([sys.executable, "-I", str(ROOT / "scripts/make_candidate_pack.py"), "A01", "c02-test", d], check=True, capture_output=True)
            self.assertNotEqual(subprocess.run([sys.executable, "-I", str(ROOT / "scripts/make_candidate_pack.py"), "A01", "c02-test", d], capture_output=True).returncode, 0)
    def test_scripts_refuse_remote_database(self):
        env = {"PATH": "/usr/bin:/bin", "DATABASE_URL": "postgresql://u:p@db.example.com:5432/postgres"}
        r = subprocess.run(["bash", str(ROOT / "scripts/grade.sh"), "A01", str(ROOT / "facilitator/A01/reference.sql")], capture_output=True, text=True, env=env)
        self.assertEqual(r.returncode, 2); self.assertIn("REFUSED", r.stderr)
if __name__ == "__main__": unittest.main()
