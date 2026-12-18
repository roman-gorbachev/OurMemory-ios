"""Local synthetic Firebase contracts. Run from the iOS repository with python3 agents/ios-emulator.py."""
import json
import os
import plistlib
import re
import subprocess
import sys
import tempfile
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request, urlopen

project = "demo-ourmemory"
namespace = project + "-default-rtdb"
root = Path(__file__).resolve().parents[1]
rules = root.parent / "firebase-ourmemory"


def call(url, method, data, token=None):
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = "Bearer " + token
    request = Request(url, json.dumps(data).encode(), headers, method=method)
    with urlopen(request, timeout=10) as response:
        return json.load(response)


def signup(email, password="local-only-123"):
    return call("http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo-ourmemory",
                "POST", {"email": email, "password": password, "returnSecureToken": True})


def patch(data, account=None, denied=False):
    url = f"http://127.0.0.1:9000/OurMemory.json?ns={namespace}"
    if account:
        url += "&auth=" + account["idToken"]
    try:
        call(url, "PATCH", data, None if account else "owner")
    except HTTPError as error:
        if denied and error.code in (401, 403):
            return
        raise
    if denied:
        raise AssertionError("Unexpected write permission")


def verify():
    admin = signup("admin@example.test", "6598321476" if os.getenv("OURMEMORY_UI_FIXTURE") == "1" else "local-only-123")
    guest = signup("visitor@example.test")
    second = signup("editor@example.test")
    signup("second@example.test")
    uid = admin["localId"]
    visitor = guest["localId"]
    seed = {
        "Admins/" + second["localId"]: True,
        "VeteranIdAliases": {f"legacy{i}": str(i) for i in range(1, 101)},
        "Veterans": {f"veteran{i}": {"id": str(i), "name": f"Test {i}"} for i in range(1, 100)},
        "Burials": {f"b{i}": {"id": f"b{i}", "latitude": 53.9, "longitude": 27.5} for i in range(1, 50)},
        "Tours": {f"t{i}": {"id": f"t{i}", "title": f"Tour {i}", "stops": [{"burialId": "b"}]} for i in range(1, 10)},
        "Submissions": {f"s{i}": {"id": f"s{i}", "status": "pending", "authorUid": visitor,
            "veteranId": "123", "contact": "", "text": "Test", "createdAt": i} for i in range(1, 100)},
        "Feedback": {f"f{i}": {"id": f"f{i}", "type": "other", "authorUid": visitor,
            "text": "Test", "status": "new", "createdAt": i} for i in range(1, 101)},
        "Accounts": {f"synthetic{i}": {"uid": f"synthetic{i}", "email": f"demo{i}@example.test"} for i in range(200)},
    }
    seed["Burials"]["b1"]["custom"] = {"original": True}
    seed["Tours"]["t1"]["stops"][0]["translations"] = {"be": {"text": False}, "extra": {"vendor": True}}
    patch(seed)
    patch({f"Admins/{uid}": True, f"SuperAdmins/{uid}": True,
           "VeteranIdSequence": 123,
           "Veterans/veteran123": {"id": "123", "name": "Test", "burialId": "b"},
           "Burials/b": {"id": "b", "latitude": 53.9, "longitude": 27.5},
           "Tours/t": {"id": "t", "title": "Tour", "stops": [{"burialId": "b", "text": "Stop"}]},
           "Submissions/s": {"id": "s", "text": "Test", "authorUid": guest["localId"],
                             "veteranId": "123", "contact": "", "status": "pending", "createdAt": 1}})
    change = {"Veterans/veteran123/name": "Changed"}
    patch(change, admin, denied=True)
    change["EditVersions/Veterans/veteran123"] = 1
    patch(change, guest, denied=True)
    patch(change, admin)
    patch({**change, "Veterans/veteran123/name": "Stale"}, admin, denied=True)
    patch({"Burials/b/latitude": 100, "EditVersions/Burials/b": 1}, admin, denied=True)
    decision = {"Submissions/s/status": "approved", "Submissions/s/reviewedBy": "",
                "Submissions/s/reviewedAt": {".sv": "timestamp"}, "Submissions/s/reply": "",
                "Veterans/veteran123/veteransInfo": ["Test"], "EditVersions/Veterans/veteran123": 2,
                "ReviewReceipts/s": {"reviewerUid": uid, "operationId": "dfada867-cd34-4f45-a7e4-38312d075223"}}
    patch(decision, admin)
    patch({**decision, "Submissions/s/status": "rejected"}, admin, denied=True)
    print("RTDB contracts passed")
    for node in ("Veterans", "Burials", "Tours", "Submissions", "Submissions/s", "VeteranIdAliases", "VeteranIdAliases/legacy1"):
        for shallow in ([False, True] if node in ("Veterans", "Burials", "Tours") else [False]):
            url = f"http://127.0.0.1:9000/OurMemory/{node}.json?ns={namespace}&auth=" + admin["idToken"]
            if shallow:
                url += "&shallow=true"
            with urlopen(url, timeout=10) as response:
                body = response.read()
                assert json.loads(body) is not None
                print(f"REST {node} shallow={shallow} bytes={len(body)}")


def emulator_environment():
    env = {**os.environ, "CI": "true", "FIREBASE_CLI_DISABLE_UPDATE_CHECK": "true",
           "OURMEMORY_UI_FIXTURE": "1" if "--ui" in sys.argv else "0"}
    if sys.platform == "darwin":
        java = subprocess.run(["/usr/libexec/java_home", "-X"], capture_output=True)
        if java.returncode == 0:
            for jdk in plistlib.loads(java.stdout):
                major = jdk["JVMVersion"].split(".")[0]
                if major.isdigit() and int(major) >= 21:
                    env["JAVA_HOME"] = jdk["JVMHomePath"]
                    env["PATH"] = str(Path(env["JAVA_HOME"]) / "bin") + os.pathsep + env["PATH"]
                    break
    return env


def launch():
    with tempfile.TemporaryDirectory() as directory:
        tmp = Path(directory)
        database = json.loads((rules / "Firebase Rules for OurMemory.txt").read_text())
        (tmp / "database.json").write_text(json.dumps({"rules": {"OurMemory": database["rules"]["OurMemory"]}}))
        storage = (rules / "Firebase Storage Rules for OurMemory.txt").read_text()
        storage, count = re.subn(r"function isOurMemoryAdmin\(\) \{.*?\n    \}",
            "function isOurMemoryAdmin() { return request.auth != null && request.auth.token.email == 'admin@example.test'; }",
            storage, flags=re.S)
        if count != 1:
            raise ValueError("Storage test roles not configured")
        (tmp / "storage.rules").write_text(storage)
        emulators = {name: {"host": "127.0.0.1", "port": port}
                     for name, port in (("database", 9000), ("auth", 9099), ("storage", 9199))}
        emulators["ui"] = {"enabled": False}
        config = {"database": {"rules": "database.json"}, "storage": {"rules": "storage.rules"}, "emulators": emulators}
        (tmp / "firebase.json").write_text(json.dumps(config))
        import shlex
        command = shlex.join([sys.executable, str(Path(__file__).resolve()), "verify"])
        if "--sdk" in sys.argv or "--ui" in sys.argv:
            target = "OurMemoryUITests" if "--ui" in sys.argv else "OurMemoryIntegrationTests"
            if "--ui" in sys.argv and "--case" in sys.argv:
                case = sys.argv[sys.argv.index("--case") + 1]
                if not re.fullmatch(r"test[A-Za-z]+", case):
                    sys.exit("Expected a UI test method name")
                target += "/EmulatorUITests/" + case
            destination = os.getenv("IOS_DESTINATION", "platform=iOS Simulator,name=iPhone 18 Pro")
            if not destination.startswith("platform=iOS Simulator,"):
                sys.exit("Simulator destination required")
            iterations = int(os.getenv("IOS_TEST_ITERATIONS", "1"))
            repeat = ["-test-iterations", str(iterations)] if iterations > 1 else []
            command += " && cd " + shlex.quote(str(root)) + " && " + shlex.join([
                "xcodebuild", "-workspace", "OurMemory.xcworkspace", "-scheme", "OurMemoryEmulator",
                "-configuration", "Emulator", "-destination", destination,
                "-disableAutomaticPackageResolution", "-jobs", "2", "ONLY_ACTIVE_ARCH=YES", "-only-testing:" + target,
                *repeat, "test-without-building" if "--reuse-build" in sys.argv else "test"])
        elif "--interactive" in sys.argv:
            command += " && echo 'Press Enter to stop' && read answer"
        subprocess.run(["firebase", "emulators:exec", "--only", "auth,database,storage", "--project", project, command],
                       cwd=tmp, check=True, env=emulator_environment())


if __name__ == "__main__":
    if sys.argv[1:] == ["verify"]:
        if os.getenv("FIREBASE_DATABASE_EMULATOR_HOST") != "127.0.0.1:9000" or os.getenv("GCLOUD_PROJECT") != project:
            sys.exit("Only the isolated demo emulator is supported")
        verify()
    else:
        launch()
