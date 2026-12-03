"""Check public hosted packages from the resolved Dart graph against OSV."""
import json
import subprocess
import sys
import urllib.request

graph = json.loads(subprocess.check_output(["dart", "pub", "deps", "--json"]))
packages = sorted(
    (p["name"], p["version"]) for p in graph["packages"] if p.get("source") == "hosted"
)
if not packages:
    sys.exit("Dart returned no hosted packages")
queries = [
    {"package": {"ecosystem": "Pub", "name": name}, "version": version}
    for name, version in packages
]
request = urllib.request.Request(
    "https://api.osv.dev/v1/querybatch",
    data=json.dumps({"queries": queries}).encode(),
    headers={"Content-Type": "application/json"},
)
with urllib.request.urlopen(request, timeout=60) as response:
    results = json.load(response)["results"]
if len(results) != len(packages):
    sys.exit("Incomplete response from OSV")
issues = [
    f"{name} {version} {vuln['id']}"
    for (name, version), result in zip(packages, results, strict=True)
    for vuln in result.get("vulns", [])
]
if issues:
    sys.exit("\n".join(issues))
print(f"OSV checked {len(packages)} hosted Dart packages")
