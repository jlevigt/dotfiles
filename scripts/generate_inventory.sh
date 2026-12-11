#!/bin/bash

# Generate the comprehensive software inventory file
OUTPUT_FILE="installed_software.txt"

{
  echo "================================================================================"
  echo "                     INSTALLED SOFTWARE INVENTORY REPORT"
  echo "                         Date: $(date)"
  echo "================================================================================"
  echo ""

  echo "--- SYSTEM PACKAGES (APT) ---"
  echo "Description: Core system utilities, libraries, and applications."
  dpkg-query -W -f='${Package} ${Version}\n' | sed 's/^/  - /'
  echo ""

  echo "--- LANGUAGE RUNTIMES & TOOLS (MISE) ---"
  echo "Description: Managed language versions and development tools."
  if command -v mise >/dev/null; then
    mise ls --installed | sed 's/^/  - /'
  else
    echo "  (Mise not found)"
  fi
  echo ""

  echo "--- SNAP PACKAGES ---"
  echo "Description: Isolated containerized applications."
  if command -v snap >/dev/null; then
    snap list | tail -n +2 | awk '{print "  - " $1 " " $2}'
  else
    echo "  (Snap not found)"
  fi
  echo ""

  echo "--- FLATPAK PACKAGES ---"
  echo "Description: Isolated desktop applications."
  if command -v flatpak >/dev/null; then
    flatpak list --columns=name,application,version | sed 's/^/  - /'
  else
    echo "  (Flatpak not found)"
  fi
  echo ""

  echo "--- GLOBAL NODE.JS PACKAGES (NPM) ---"
  echo "Description: JavaScript tools and libraries installed globally."
  if command -v npm >/dev/null; then
    npm list -g --depth=0 | grep -E '├──|└──' | sed -E 's/[├└]──/  - /'
  else
    echo "  (NPM not found)"
  fi
  echo ""

  echo "--- PYTHON PACKAGES (PIP) ---"
  echo "Description: Python packages installed in the primary environment."
  if command -v pip >/dev/null; then
    pip list --format=columns | tail -n +3 | awk '{print "  - " $1 " " $2}'
  else
    echo "  (Pip not found)"
  fi
  echo ""

} > "$OUTPUT_FILE"

echo "Report generated: $OUTPUT_FILE"
