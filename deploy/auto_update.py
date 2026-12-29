"""Ubuntu VPS: deploy the tested main image without giving CI access to SSH."""
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
from urllib.request import Request, urlopen

DEPLOY = Path("/opt/topdownflag/deploy")
PROGRAM = Path("/usr/local/libexec/topdownflag-update")
UNIT = "topdownflag-update"
IMAGE = "ghcr.io/thangle217/onlinetopdownshooter-web"
API = ("https://api.github.com/repos/thangle217/OnlineTopdownShooter/actions/"
       "workflows/topdownflag-web.yml/runs?branch=main&event=push&per_page=1")
FAILED = Path(".failed-release")
SERVICE = f"""[Unit]
Description=Deploy the tested TopdownFlag main image
After=network-online.target docker.service
Wants=network-online.target
Requires=docker.service

[Service]
Type=oneshot
WorkingDirectory={DEPLOY}
ExecStart=/usr/bin/python3 -u {PROGRAM}
TimeoutStartSec=35min
UMask=0077
"""
TIMER = """[Unit]
Description=Check TopdownFlag releases every five minutes

[Timer]
OnActiveSec=5min
OnUnitInactiveSec=5min
AccuracySec=10s

[Install]
WantedBy=timers.target
"""


def run(*args):
    subprocess.run(args, check=True)


def output(*args):
    return subprocess.check_output(args, text=True).strip()


def atomic(path, data):
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as tmp:
        tmp.write(data)
    os.replace(tmp.name, path)


def release():
    request = Request(API, headers={"Accept": "application/vnd.github+json",
                                    "User-Agent": "topdownflag-vps"})
    with urlopen(request, timeout=20) as response:
        latest = json.load(response)["workflow_runs"][0]
    if (latest["event"], latest["head_branch"], latest["status"], latest["conclusion"]) != (
            "push", "main", "completed", "success"):
        return None
    sha = latest["head_sha"]
    if not re.fullmatch("[0-9a-f]{40}", sha):
        raise ValueError("Invalid commit ID")
    return sha


def running():
    container = output("docker", "compose", "ps", "-q", "app")
    if not container:
        raise RuntimeError("No running app. Check docker compose ps -a.")
    state = output("docker", "inspect", "--format",
                   "{{.State.Health.Status}} {{.Image}}", container)
    health, image_id = state.split()
    if health != "healthy":
        raise RuntimeError("Existing app is not healthy. Inspect it before updating.")
    return image_id


def revision(image):
    return output("docker", "image", "inspect", "--format",
                  '{{index .Config.Labels "org.opencontainers.image.revision"}}', image)


def pin_env(digest):
    path = Path(".env")
    data = path.read_text()
    updated, count = re.subn(r"(?m)^OUTPOST_IMAGE=.*$", "OUTPOST_IMAGE=" + digest, data)
    if count != 1:
        raise ValueError("Expected one OUTPOST_IMAGE entry in deploy/.env")
    if data != updated:
        atomic(path, updated.encode())


def update():
    sha = release()
    if not sha:
        print("Latest main push has not passed CI. Keeping current release.")
        return
    current = running()
    if revision(current) == sha:
        print("Already running", sha)
        return
    if FAILED.exists() and FAILED.read_text().strip() == sha:
        raise RuntimeError("Release blocked after failed deployment: " + sha)
    if shutil.disk_usage(output("docker", "info", "--format", "{{.DockerRootDir}}")).free < 2 * 1024**3:
        raise RuntimeError("Less than 2 GiB free on Docker disk. Review docker system df.")
    tag = IMAGE + ":" + sha
    run("docker", "pull", tag)
    refs = json.loads(output("docker", "image", "inspect", "--format", "{{json .RepoDigests}}", tag))
    digest = next(ref for ref in refs if re.fullmatch(re.escape(IMAGE) + "@sha256:[0-9a-f]{64}", ref))
    if revision(digest) != sha:
        raise RuntimeError("Image revision does not match GitHub Actions")
    if release() != sha or running() != current:
        print("Release or running app changed during download. Deferring.")
        return
    # The normal updater owns the shared backup/deployment lock, drains rooms,
    # checks SQLite and waits for container health, rolling back on failure.
    try:
        run("sh", "./update.sh", digest)
    except subprocess.CalledProcessError:
        atomic(FAILED, (sha + "\n").encode())
        raise
    # update.sh also exits 0 if a manual backup holds the lock.
    if revision(running()) != sha:
        print("Update deferred. Will retry on next check.")
        return
    pin_env(digest)
    FAILED.unlink(missing_ok=True)
    print("Deployed", sha)


def install():
    if os.geteuid() != 0:
        raise PermissionError("Install as root on the VPS.")
    for name in [".env", "update.sh", "compose.yaml"]:
        if not Path(name).is_file():
            raise RuntimeError("Missing deploy/" + name)
    running()
    PROGRAM.parent.mkdir(parents=True, exist_ok=True)
    atomic(PROGRAM, Path(__file__).read_bytes())
    for suffix, content in [(".service", SERVICE), (".timer", TIMER)]:
        path = Path("/etc/systemd/system") / (UNIT + suffix)
        atomic(path, content.encode())
        path.chmod(0o644)
    run("systemctl", "daemon-reload")
    run("systemctl", "enable", "--now", UNIT + ".timer")
    try:
        run("systemctl", "start", UNIT + ".service")
    finally:
        run("journalctl", "-u", UNIT + ".service", "--no-pager", "-n", "12")
    run("systemctl", "is-active", UNIT + ".timer")
    run("systemctl", "list-timers", UNIT + ".timer", "--no-pager")
    print("TOPDOWNFLAG_AUTO_UPDATE_OK")


if __name__ == "__main__":
    os.chdir(DEPLOY)
    if sys.argv[1:] == ["--install"]:
        install()
    elif not sys.argv[1:]:
        update()
    else:
        sys.exit("Usage: auto_update.py [--install]")
