from __future__ import annotations

import sys
import xml.etree.ElementTree as ET
from pathlib import Path

EXPECTED_MODULES = ("RSConfig", "RecordStore")
SCRIPT_CLASSES = {"ModuleScript", "Script", "LocalScript"}


def instance_name(item: ET.Element) -> str:
    properties = item.find("./Properties")
    if properties is None:
        return ""

    for prop in properties:
        if prop.tag == "string" and prop.attrib.get("name") == "Name":
            return prop.text or ""

    return ""


def fail(message: str) -> None:
    print(message, file=sys.stderr)
    raise SystemExit(1)


def main() -> None:
    if len(sys.argv) != 2:
        fail("usage: verify_two_module_install.py <rojo-build.rbxlx>")

    build_path = Path(sys.argv[1])
    if not build_path.is_file():
        fail(f"Rojo build output does not exist: {build_path}")

    try:
        root = ET.parse(build_path).getroot()
    except (ET.ParseError, OSError) as error:
        fail(f"could not parse Rojo build output: {error}")

    items = root.findall(".//Item")
    scripts = [item for item in items if item.attrib.get("class") in SCRIPT_CLASSES]
    modules = [item for item in scripts if item.attrib.get("class") == "ModuleScript"]
    module_names = tuple(sorted(instance_name(item) for item in modules))

    if module_names != EXPECTED_MODULES:
        fail(
            "default.project.json must install exactly two ModuleScripts named "
            f"{EXPECTED_MODULES}; found {module_names}"
        )

    if len(scripts) != len(EXPECTED_MODULES):
        installed = tuple(
            (item.attrib.get("class"), instance_name(item))
            for item in scripts
        )
        fail(f"default install must contain no Script or LocalScript; found {installed}")

    data_model = root
    if root.attrib.get("class") != "DataModel":
        explicit_data_model = root.find("./Item[@class='DataModel']")
        if explicit_data_model is not None:
            data_model = explicit_data_model

    server_script_service = data_model.find("./Item[@class='ServerScriptService']")
    if server_script_service is None:
        service_names = tuple(
            instance_name(item)
            for item in data_model.findall("./Item")
            if item.attrib.get("class") == "ServerScriptService"
        )
        fail(
            "default install must contain ServerScriptService directly under the "
            f"Rojo DataModel root; found service names {service_names}"
        )

    packages = [
        item
        for item in server_script_service.findall("./Item")
        if item.attrib.get("class") == "Folder" and instance_name(item) == "RecordStore"
    ]
    if len(packages) != 1:
        fail(f"default install must contain one ServerScriptService.RecordStore folder; found {len(packages)}")

    package_modules = [
        item for item in packages[0].findall("./Item")
        if item.attrib.get("class") == "ModuleScript"
    ]
    package_names = tuple(sorted(instance_name(item) for item in package_modules))
    if package_names != EXPECTED_MODULES:
        fail(f"RecordStore package folder must contain exactly {EXPECTED_MODULES}; found {package_names}")

    print("Default Rojo install contains exactly RecordStore and RSConfig ModuleScripts.")


if __name__ == "__main__":
    main()
