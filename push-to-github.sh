#!/usr/bin/env bash
# Push this project to GitHub. Usage: ./push-to-github.sh
set -e

read -r -p "GitHub username: " GH_USER
if [ -z "$GH_USER" ]; then
  echo "Username is empty, aborted."
  exit 1
fi

read -r -p "Repository name [RadStudio12-CityAds-Android]: " GH_REPO
GH_REPO=${GH_REPO:-RadStudio12-CityAds-Android}

REMOTE_URL="https://github.com/${GH_USER}/${GH_REPO}.git"
echo "Remote: $REMOTE_URL"

if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "$REMOTE_URL"
else
  git remote add origin "$REMOTE_URL"
fi

git branch -M main
git push -u origin main

echo ""
echo "Done! Open https://github.com/${GH_USER}/${GH_REPO} in your browser."
