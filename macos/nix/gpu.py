"""One Apple Silicon sample per launchd invocation. No listening socket."""
import json
import plistlib
import subprocess
import time
import urllib.request


def read(*args):
    return subprocess.check_output(args, timeout=4)


def sample():
    devices = plistlib.loads(read("/usr/sbin/ioreg", "-r", "-c", "IOAccelerator", "-d", "1", "-a"))
    for device in devices:
        stats = device.get("PerformanceStatistics", {})
        if "Device Utilization %" in stats:
            for key, name in [
                ("Device Utilization %", "mac_gpu_utilization_percent"),
                ("In use system memory", "mac_gpu_memory_in_use_bytes"),
                ("Alloc system memory", "mac_gpu_memory_allocated_bytes"),
            ]:
                if key in stats:
                    yield name, stats[key]
            break
    pressure = int(read("/usr/sbin/sysctl", "-n", "kern.memorystatus_vm_pressure_level"))
    yield "mac_memory_pressure_level", pressure


if __name__ == "__main__":
    timestamp = str(time.time_ns())
    metrics = [
        {"name": name, "gauge": {"dataPoints": [{"timeUnixNano": timestamp, "asInt": str(value)}]}}
        for name, value in sample()
    ]
    payload = {"resourceMetrics": [{"scopeMetrics": [{"metrics": metrics}]}]}
    request = urllib.request.Request(
        "http://127.0.0.1:9090/api/v1/otlp/v1/metrics",
        data=json.dumps(payload).encode(), headers={"Content-Type": "application/json"})
    with urllib.request.build_opener(urllib.request.ProxyHandler({})).open(request, timeout=4) as response:
        response.read()
