from pathlib import Path
import shutil

project_dir = Path.home() / "aws-resource-monitor"
main_file = project_dir / "main.sh"

old_code = '''done

echo ""
echo "Generating consolidated monitoring report..."'''

new_code = '''done

if [[ "$FAILED" -gt 0 ]]; then
    echo ""
    echo "ERROR: $FAILED monitoring module(s) failed."
    echo "Skipping consolidated report and health checks to prevent stale data."
    exit 1
fi

echo ""
echo "Generating consolidated monitoring report..."'''

if not main_file.exists():
    raise SystemExit("ERROR: main.sh not found.")

content = main_file.read_text()

if new_code in content:
    print("Already updated. No changes required.")
elif old_code in content:
    backup = main_file.with_suffix(".sh.bak")
    shutil.copy2(main_file, backup)

    content = content.replace(old_code, new_code, 1)
    main_file.write_text(content)

    print("SUCCESS: main.sh updated.")
    print(f"Backup created: {backup}")
else:
    raise SystemExit("ERROR: Expected code section not found. No changes made.")
