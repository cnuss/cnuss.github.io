# Work on cnuss.github.io

Each cloud task has its own isolated workspace. Use the existing checkout at /workspace/cnuss.github.io. Create a Git worktree only when explicitly requested. Edit site files in the checkout. The installed Ruby, Bundler Gemfile and lockfile, gems, Sass cache, and generated site live under /workspace/.cnuss-pages.

If the toolchain or gems are missing, run `bash /workspace/cnuss.github.io/scripts/setup-cloud.sh`. Use the same command in the Cloud environment's **Install script** field to run setup during provisioning.

From a Bash shell, activate the prepared environment:

```sh
cd /workspace/.cnuss-pages
export PATH="/workspace/.cnuss-pages/ruby-3.3.14/bin:$PATH"
export BUNDLE_GEMFILE=/workspace/.cnuss-pages/Gemfile
export BUNDLE_PATH=/workspace/.cnuss-pages/gems
export BUNDLE_FROZEN=true
export PAGES_REPO_NWO=cnuss/cnuss.github.io
```

Build with:

```sh
env GIT_DIR=/workspace/cnuss.github.io/.git GIT_WORK_TREE=/workspace/cnuss.github.io bundle exec jekyll build --destination /workspace/.cnuss-pages/site --source /workspace/cnuss.github.io
```

For a local development server, reuse the listener if it already serves this site. Otherwise run the following from the activated shell. Restart the server in new cloud tasks when needed, since the process is independent of the prepared files.

```sh
env GIT_DIR=/workspace/cnuss.github.io/.git GIT_WORK_TREE=/workspace/cnuss.github.io bundle exec jekyll serve --host 127.0.0.1 --port 4000 --destination /workspace/.cnuss-pages/site --source /workspace/cnuss.github.io
```

From a second shell after startup, verify the homepage, the theme stylesheet, and the exact public-key bytes:

```bash
set -euo pipefail
check_dir=$(mktemp -d)
trap 'rm -rf -- "$check_dir"' EXIT
curl -fsS --max-time 10 http://127.0.0.1:4000/ -o "$check_dir/index.html"
rg -F 'GitHub Personal' "$check_dir/index.html"
curl -fsS --max-time 10 http://127.0.0.1:4000/assets/css/style.css -o "$check_dir/style.css"
test -s "$check_dir/style.css"
curl -fsS --max-time 10 http://127.0.0.1:4000/.well-known/cnuss.gpg -o "$check_dir/cnuss.gpg"
cmp /workspace/cnuss.github.io/.well-known/cnuss.gpg "$check_dir/cnuss.gpg"
```

The GitHub Metadata plugin may warn that remote metadata is unavailable locally. This site's homepage, theme, and public key build without GitHub API credentials.
