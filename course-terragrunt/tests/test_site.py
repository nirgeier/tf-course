import re
import runpy
import tempfile
import unittest
from html import escape, unescape
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urlsplit
from zipfile import ZipFile


ROOT = Path(__file__).resolve().parents[2]
BUILDER = runpy.run_path(str(ROOT / "build-site.py"))


class Links(HTMLParser):
    def __init__(self, markup):
        super().__init__()
        self.urls = []
        self.course_cards = []
        self.feed(markup)

    def handle_starttag(self, tag, attrs):
        self.urls.extend(value for key, value in attrs if key in ("href", "src"))
        attrs = dict(attrs)
        if tag == "a" and attrs.get("aria-label", "").startswith("Open ") and attrs.get("class") == "btn":
            self.course_cards.append((attrs["aria-label"], attrs["href"]))


class CourseSiteTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.temp = Path(temp.name).resolve()

    def test_markdown_keeps_numbered_steps_separate_from_bulleted_notes(self):
        steps = "1. First step\n    - Step detail\n2. Second step"
        notes = "- Note\n    - Note detail"
        for separator in ("\n", "\n\n"):
            with self.subTest(separator=separator):
                rendered, _ = BUILDER["md_to_html"](steps + separator + notes)
                self.assertEqual(rendered, (
                    "<ol><li>First step<ul><li>Step detail</li></ul></li><li>Second step</li></ol>\n"
                    "<ul><li>Note<ul><li>Note detail</li></ul></li></ul>"
                ))

    def test_catalog_card_order_and_course_return_navigation(self):
        site = self.temp / "site"
        BUILDER["_build"](site)
        cards = Links((site / "index.html").read_text()).course_cards
        self.assertEqual(cards, [
            ("Open Terraform Course", "terraform-course/"),
            ("Open Terraform Modules Course", "course-modules/"),
            ("Open Packer Course", "course-packer/"),
            ("Open Terragrunt Course", "course-terragrunt/"),
            ("Open Vault Course", "course-vault/"),
            ("Open Consul Course", "course-consul/"),
        ])
        css = "assets/codewizard.css"
        for name, slug in cards:
            with self.subTest(course=slug):
                child = site / slug
                index = (child / "index.html").read_text()
                self.assertIn(name.removeprefix("Open "), index)
                self.assertIn("../", Links(index).urls)
                lab = next((child / "labs").glob("01-*.html"))
                self.assertIn("../../", Links(lab.read_text()).urls)
                self.assertEqual((site / css).read_bytes(), (child / css).read_bytes())
        for lab in (site / "terraform-course" / "labs").glob("*.html"):
            redirect = (site / "labs" / lab.name).read_text()
            self.assertIn(f"url=../terraform-course/labs/{lab.name}", redirect)

    def test_standalone_courses_links_and_assets_stay_inside_their_sites(self):
        for key in ("TERRAGRUNT", "PACKER", "VAULT", "CONSUL"):
            site = self.temp / key
            BUILDER["_build"](site, standalone=BUILDER[key])
            for page in site.rglob("*.html"):
                for link in Links(page.read_text()).urls:
                    parsed = urlsplit(link)
                    if parsed.scheme or parsed.netloc or not parsed.path:
                        continue
                    with self.subTest(course=key, page=page.name, link=link):
                        target = (page.parent / parsed.path).resolve()
                        self.assertTrue(target.is_relative_to(site))
                        self.assertTrue(target.exists())

    def test_portal_links_to_the_complete_copyable_setup_script(self):
        site = self.temp / "site"
        BUILDER["_build"](site)
        self.assertIn("setup.html", Links((site / "index.html").read_text()).urls)
        page = (site / "setup.html").read_text()
        code = re.findall(r'<pre[^>]*><code[^>]*>(.*?)</code></pre>', page, re.DOTALL)
        self.assertEqual(len(code), 1)
        self.assertEqual(unescape(code[0]), (ROOT / "setup-gcp.sh").read_text())
        self.assertIn('aria-label="Copy code to clipboard"', page)

    def test_project_guide_is_linked_and_included_in_download(self):
        site = self.temp / "site"
        BUILDER["_build"](site, standalone=BUILDER["TERRAGRUNT"])
        index = (site / "index.html").read_text()
        self.assertIn("Start Kubernetes mini-project", index)
        project_link = next(link for link in Links(index).urls if "Mini-Project" in link)
        project = (site / project_link).read_text()
        self.assertIn("Create the local cluster", project)
        self.assertIn("Verify the live application", project)
        with ZipFile(site / "assets/terragrunt-labs.zip") as archive:
            guide = archive.read("terragrunt-labs/kubernetes/README.md").decode()
        self.assertIn("Create the local cluster", guide)
        self.assertIn("Verify the live application", guide)

    def test_lab_download_omits_generated_and_private_files(self):
        examples = self.temp / "examples"
        examples.mkdir()
        for name in ("README.md", ".gitignore", "root.hcl", "terraform.tfstate", "secret.tfvars"):
            (examples / name).touch()
        (examples / "kubernetes").mkdir()
        (examples / "kubernetes" / "README.md").touch()
        for name in (".terragrunt-stack", ".terragrunt-cache", ".kube"):
            hidden = examples / name
            hidden.mkdir()
            (hidden / "provider.tf").touch()
        path = self.temp / "terragrunt-labs.zip"
        BUILDER["build_archive"](examples, path, readmes=("README.md", ".gitignore", "kubernetes/README.md"),
                                 extensions=(".hcl", ".tf"))
        with ZipFile(path) as archive:
            self.assertCountEqual(archive.namelist(), [
                "terragrunt-labs/README.md",
                "terragrunt-labs/.gitignore",
                "terragrunt-labs/kubernetes/README.md",
                "terragrunt-labs/root.hcl",
            ])

    def test_packer_capstone_and_its_files_are_downloadable(self):
        site = self.temp / "site"
        BUILDER["_build"](site, standalone=BUILDER["PACKER"])
        index = (site / "index.html").read_text()
        self.assertIn("Start Packer + Terraform capstone", index)
        project_link = next(link for link in Links(index).urls if "Roll-Back" in link)
        self.assertIn("Roll back to the exact v1 image", (site / project_link).read_text())
        with ZipFile(site / "assets/packer-labs.zip") as archive:
            self.assertCountEqual(archive.namelist(), [
                f"packer-labs/{name}" for name in (
                    ".gitignore", "README.md", "capstone/README.md",
                    "capstone/image/bake.sh", "capstone/image/web.pkr.hcl", "capstone/image/v1.pkrvars.hcl",
                    "capstone/image/v2.pkrvars.hcl", "capstone/deploy/main.tf",
                )
            ])
            guide = archive.read("packer-labs/capstone/README.md").decode()
            self.assertIn("Roll back to the exact v1 image", guide)

    def test_packer_walkthrough_exposes_full_files_and_copyable_task_solutions(self):
        site = self.temp / "packer"
        BUILDER["_build"](site, standalone=BUILDER["PACKER"])
        examples = ROOT / "course-packer" / "labs"
        for lab, files in {
            "01": (".gitignore",),
            "02": ("capstone/image/bake.sh", "capstone/image/web.pkr.hcl", "capstone/image/v1.pkrvars.hcl"),
            "07": ("capstone/deploy/main.tf",),
            "09": ("capstone/image/v2.pkrvars.hcl",),
        }.items():
            page = next((site / "labs").glob(f"{lab}-*.html")).read_text()
            blocks = re.findall(r'<pre[^>]*><code[^>]*>(.*?)</code></pre>', page, re.DOTALL)
            for name in files:
                with self.subTest(file=name, lab=lab):
                    self.assertIn(escape((examples / name).read_text().rstrip("\n"), quote=False), blocks)
            if lab == "02":
                self.assertIn("FROM nginx:alpine\nARG RELEASE=v1", page)
                self.assertIn("docker build --build-arg RELEASE=v1", page)

        index = (site / "index.html").read_text()
        solutions = re.findall(r'<div class="task-solution-body">(.*?)</div></details>', index, re.DOTALL)
        self.assertEqual(len(solutions), 9)
        for solution in solutions:
            self.assertIn('aria-label="Copy code to clipboard"', solution)

    def test_vault_and_consul_capstones_package_only_their_own_files(self):
        cases = (
            ("vault", "Rotate and Revoke Application Secrets", ["app-read.hcl"]),
            ("consul", "Discover Healthy Services and Recover from Failure", ["compose.yaml", "kv-writer.hcl"]),
        )
        site = self.temp / "site"
        BUILDER["_build"](site)
        for name, title, files in cases:
            with self.subTest(course=name):
                child = site / f"course-{name}"
                index = (child / "index.html").read_text()
                self.assertIn(f"Start {name.title()} capstone", index)
                project_link = next(link for link in Links(index).urls if "07-Capstone-" in link)
                self.assertIn(title, (child / project_link).read_text())
                with ZipFile(child / f"assets/{name}-labs.zip") as archive:
                    self.assertCountEqual(archive.namelist(), [
                        f"{name}-labs/{path}" for path in (
                            ".gitignore", "README.md", "capstone/README.md",
                            *(f"capstone/{file}" for file in files),
                        )
                    ])

    def test_modules_course_renders_complete_files_and_task_solutions(self):
        site = self.temp / "modules"
        BUILDER["_build"](site, standalone=BUILDER["MODULES"])
        examples = ROOT / "course-modules" / "labs"
        files_by_lab = {
            "01": (".gitignore", "module/versions.tf"),
            "03": ("module/variables.tf",),
            "04": ("module/main.tf", "module/outputs.tf"),
            "05": ("module/tests/nginx.tftest.hcl",),
            "06": ("module/examples/kind/main.tf",),
            "07": ("module/README.md",),
        }
        for lab, files in files_by_lab.items():
            page = next((site / "labs").glob(f"{lab}-*.html")).read_text()
            blocks = re.findall(r'<pre[^>]*><code[^>]*>(.*?)</code></pre>', page, re.DOTALL)
            for name in files:
                with self.subTest(file=name, lab=lab):
                    source = (examples / name).read_text().rstrip("\n")
                    self.assertIn(escape(source, quote=False), blocks)

        consumer = next((site / "labs").glob("08-*.html")).read_text()
        self.assertRegex(consumer, (
            r'(?s)<code[^>]*>terraform \{[^<]*source\s+= "YOUR_GITHUB_OWNER/nginx/kubernetes"'
            r'[^<]*output "service_port"[^<]*</code>'
        ))
        index = (site / "index.html").read_text()
        solutions = re.findall(r'<div class="task-solution-body">(.*?)</div></details>', index, re.DOTALL)
        self.assertEqual(len(solutions), 3)
        for solution, checkpoint in zip(solutions, (
            'target_port = "wrong"',
            'terraform apply task-scale.tfplan',
            'terraform init -upgrade',
        )):
            with self.subTest(checkpoint=checkpoint):
                self.assertIn('aria-label="Copy code to clipboard"', solution)
                self.assertIn(checkpoint, solution)

if __name__ == "__main__":
    unittest.main()
