"""Publish only the reviewed desktop candidate, without changing latest or older releases."""
from pathlib import Path
import hashlib
import json
import os
import re
import subprocess
import tempfile
import zipfile

REPO = "Pengjingyu1992/Compositor-ZH"
ROOT = Path(__file__).resolve().parents[2]
PLATFORMS = {
    "windows": (".github/workflows/windows-verify.yml", "compositor-windows-x64"),
    "linux": (".github/workflows/linux-verify.yml", "compositor-linux-x64"),
}

def gh(*args):
    return subprocess.check_output(["gh", *map(str, args)], cwd=ROOT)

def git(*args):
    return subprocess.check_output(["git", *map(str, args)], cwd=ROOT)

def load_request(data):
    if set(data) != {"version", "source_sha", "runs"}:
        raise ValueError("Unexpected desktop publication request fields")
    version, source, runs = (data[k] for k in ("version", "source_sha", "runs"))
    if not isinstance(version, str) or not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+-alpha\.[0-9]+", version):
        raise ValueError("Only a new desktop alpha can be published here")
    if not isinstance(source, str) or not re.fullmatch(r"[a-f0-9]{40}", source):
        raise ValueError("An exact source commit is required")
    if not isinstance(runs, dict) or set(runs) != set(PLATFORMS) or not all(type(i) is int and i > 0 for i in runs.values()) or len(set(runs.values())) != len(PLATFORMS):
        raise ValueError("An independent build ID for each platform is required")
    return version, source, runs

def run_matches(run, run_id, source, expected_path, candidate_branch="main"):
    return (run.get("id") == run_id and run.get("head_sha") == source
            and run.get("head_branch") in {"main", candidate_branch} and run.get("event") == "push"
            and run.get("status") == "completed" and run.get("conclusion") == "success"
            and run.get("path") == expected_path
            and (run.get("head_repository") or {}).get("full_name") == REPO)

def sha(f):
    h = hashlib.sha256()
    with f.open("rb") as reader:
        for block in iter(lambda: reader.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()

def audit_directory(root, platform, source, version):
    checksum_paths = list(root.rglob("SHA256SUMS.txt"))
    if len(checksum_paths) != 1:
        raise ValueError(f"{platform}: one checksum manifest required")
    directory = checksum_paths[0].parent
    review_path = directory / "PACKAGE-REVIEW.json"
    review = json.loads(review_path.read_text())
    if review.get("sourceCommit") != source or review.get("privatePatternMatches") != 0:
        raise ValueError(f"{platform}: package review not tied to clean candidate")
    kinds = r"(?:exe|zip)" if platform == "windows" else r"(?:AppImage|deb|rpm|tar\.gz|zip)"
    product = re.compile(r"Compositor-" + re.escape(platform.title()) + r"-" + re.escape(version) + r"-(?:x64|amd64|x86_64)\." + kinds)
    entries = {}
    for line in checksum_paths[0].read_text().splitlines():
        match = re.fullmatch(r"([a-f0-9]{64})  ([A-Za-z0-9._-]+)", line)
        if not match:
            raise ValueError("Unsafe checksum entry")
        digest, name = match.groups()
        path = directory / name
        if name in entries or not product.fullmatch(name) or not path.is_file() or path.is_symlink() or sha(path) != digest:
            raise ValueError("Unsigned or mismatched desktop payload")
        if path.suffix == ".zip":
            with zipfile.ZipFile(path) as archive:
                if archive.testzip() is not None or any(name.startswith(("/", "\\")) or re.search(r"(^|[/\\])\.\.([/\\]|$)", name) for name in archive.namelist()):
                    raise ValueError("Desktop ZIP integrity/path check failed")
        entries[name] = path
    extensions = {path.suffix for path in entries.values()}
    if platform == "windows" and extensions != {".exe", ".zip"}:
        raise ValueError("Windows installer and portable ZIP both required")
    if platform == "linux" and (len(entries) != 3 or not {".AppImage", ".deb"}.issubset(extensions) or not any(name.endswith(".tar.gz") for name in entries)):
        raise ValueError("Linux AppImage, DEB and portable tar.gz are required")
    if set(review.get("artifacts", [])) != set(entries):
        raise ValueError("Reviewed assets differ from checksum inventory")
    return entries, review_path

def assemble(work, version, source, runs):
    assets = work / "output"
    assets.mkdir()
    hashes = {}
    for platform, run in runs.items():
        folder = work / platform
        folder.mkdir()
        gh("run", "download", run["id"], "--repo", REPO, "--name", PLATFORMS[platform][1], "--dir", folder)
        entries, review = audit_directory(folder, platform, source, version)
        entries[f"{platform.upper()}-PACKAGE-REVIEW.json"] = review
        for name, path in entries.items():
            dest = assets / name
            if dest.exists():
                raise ValueError("Duplicate release payload name")
            import shutil
            shutil.copyfile(path, dest)
            hashes[name] = sha(dest)
    source_zip = assets / ("Compositor-" + version + "-desktop-source.zip")
    git("archive", "--format=zip", "--prefix=Compositor-ZH/", "--output", source_zip, source)
    hashes[source_zip.name] = sha(source_zip)
    info = assets / "BUILD-INFO.json"
    info.write_text(json.dumps({"version": version, "source_sha": source, "workflows": {
        k: {field: v[field] for field in ("id", "html_url", "conclusion")} for k, v in runs.items()
    }, "payload_sha256": hashes}, indent=2) + "\n")
    hashes[info.name] = sha(info)
    (assets / "SHA256SUMS.txt").write_text("".join(f"{v}  {k}\n" for k,v in sorted(hashes.items())))
    return assets

def main():
    if os.environ.get("GITHUB_ACTIONS") != "true" or os.environ.get("GITHUB_REPOSITORY") != REPO or os.environ.get("GITHUB_REF") != "refs/heads/main":
        raise ValueError("Publication must run in the approved cloud workflow on main")
    version, source, ids = load_request(json.loads((ROOT / ".github/desktop-release.json").read_text()))
    git("merge-base", "--is-ancestor", source, "HEAD")
    package = json.loads(git("show", source + ":windows/package.json"))
    if package["version"] != version:
        raise ValueError("Package manifest version does not match request")
    runs = {p: json.loads(gh("api", f"repos/{REPO}/actions/runs/{i}")) for p, i in ids.items()}
    if not all(run_matches(runs[p], i, source, PLATFORMS[p][0], "desktop-candidate-" + version) for p, i in ids.items()):
        raise ValueError("Every approved cloud build must have passed at this source commit")
    tag = "desktop-v" + version
    if git("ls-remote", "origin", "refs/tags/" + tag).strip():
        raise ValueError("Refusing to replace an existing desktop release or tag")
    with tempfile.TemporaryDirectory(prefix="compositor-desktop-") as temp:
        work = Path(temp)
        assets = assemble(work, version, source, runs)
        body = work / "notes.md"
        body.write_text(
            "叠绘 Windows 10/11 x64 与 Linux x86_64 预览。本次仅更新两个桌面平台，macOS 仍是仓库的最新版。\n\n"
            "从同一审查后的桌面源码构建，安装包、源码、许可与 SHA-256 随附。"
            "未经 Windows Authenticode 签名；云端测试不能替代真机显卡、数位板和输入法测试。\n\n"
            f"源码：[{source}](https://github.com/{REPO}/commit/{source})\n\n"
            + "\n".join(f"- [{p} 构建和测试]({r['html_url']})" for p,r in runs.items()) + "\n"
        )
        files = sorted(assets.iterdir())
        gh("release", "create", tag, "--repo", REPO, "--target", source, "--title", f"叠绘 / Compositor Windows & Linux {version}",
           "--notes-file", body, "--draft", "--prerelease", "--latest=false", *files)
        draft = json.loads(gh("release", "view", tag, "--repo", REPO, "--json", "isDraft,isPrerelease,targetCommitish,assets"))
        actual = {x["name"]: (x["size"], x.get("digest")) for x in draft["assets"]}
        if not draft["isDraft"] or not draft["isPrerelease"] or draft["targetCommitish"] != source or actual != {x.name:(x.stat().st_size, "sha256:"+sha(x)) for x in files}:
            raise ValueError("Draft verification failed; leaving the candidate private")
        gh("release", "edit", tag, "--repo", REPO, "--draft=false", "--prerelease", "--latest=false")
        print(f"Published verified secondary desktop preview: https://github.com/{REPO}/releases/tag/{tag}")

if __name__ == "__main__":
    main()
