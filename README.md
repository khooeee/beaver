# Beaver

This is a single player coding agent project manager focused on speed & token efficiency.  I typically pair this setup with birdsong.  Firstmate inspired the creation of this project.

To get started, start your coding agent in the beaver folder with all your Github repos under the projects directory, and begin working across multiple projects from the same session easily.

You can run multiple sessions in the same beaver folder doing different things at the same time because all code changes happen in linked worktrees by default.

## Setup

```sh
cd
git clone git@github.com:khooeee/beaver.git
```

Put your actual code files in `~/beaver-code`.  Create the projects symlink with:

```sh
cd ~/beaver
ln -s ../beaver-code projects
```

Rationale: Claude Code and Pi will walk upwards and load `AGENTS.md`.  If your code was in `~/beaver/projects` and you created the symlink `~/beaver-code` instead, you would likely find that when you start your Claude Code or Pi session in `~/beaver-code/projectName`, it starts to create worktrees for your changes as if it was following beaver's rules which is likely what you didn't intend.

Add `WORKSPACE.md` to describe your workspace: shorthand for projects or their subdirectories, data sources, and the tools and logins available on your machine. It's ignored by Git, so it stays personal.

## Default Conventions

- Any requested code change will create a worktree, push the relevant changes & open a PR immediately.  Any further changes will commit and push to the PR.
- When the PR is merged or closed, it will delete all associated worktrees & branches.  If your main worktree is on the same branch, it will also switch back to the default branch and fast forward it to latest.  Merging runs `bin/gh-merge <project>#<number> ...`, which does the merge and all of this cleanup in one step.
- `bin/gh-checkout` takes one `<project>#<number>`, pull request URL, or `<project>:<branch>`. It checks out the branch in the project's main worktree and rebases it onto the latest default branch. Checking out the default branch fast-forwards it.
- Whenever `gh-checkout` or `gh-merge` rebases a branch in a main worktree, it force-pushes it (`--force-with-lease`) if the branch is your own open PR and GitHub has nothing the local copy lacks, so the PR stays in sync. Other people's branches are never pushed.
- `bin/worktree-prune` lists worktrees that hold nothing unsaved (merged or closed PRs, copies of what's already on GitHub, branches with no commits) and removes them with `--yes`. It skips anything with uncommitted changes, commits not on GitHub, an open PR, or a commit or checkout in the last day. `gh-merge` runs it on the projects it merged.
- `bin/gh-merge --admin` merges with admin rights.

## Per-project settings

A project can have a `beaver.conf` at its root, in Git config syntax:

```ini
[merge]
    autoMerge = true
    adminMerge = true
```

- `autoMerge = true`: agents merge their own PRs as soon as they open them, by running `bin/gh-merge --auto`. It leaves a PR open and says why when it's a draft, a reviewer requested changes, it's checked out in your main worktree, or a check failed, is still running or hasn't started yet. Agents also leave it open when you ask them to hold, their checks failed, or they need a decision from you.
- `adminMerge = true`: `bin/gh-merge` admin-merges by default, but only when no check failed or is still running and no reviewer requested changes.

Both are off when missing. A `beaver.conf` in Beaver's own folder does the same for Beaver's pull requests, which the scripts call `beaver#<number>`.

Beaver reads the file in the project's main worktree, not the copy on GitHub. Commit it to share the settings, or gitignore it to keep them to yourself. Because it's the file on disk, checking out a branch that changes `beaver.conf` changes the settings too. Ask an agent to turn a setting on or off: it edits an uncommitted file directly, and opens and merges a PR for a committed one.

## Why the name beaver?

I love beavers.  They are one of the most famous builders in the animal kingdom.  They build dams, lodges, canals and food caches.  Like me, they love to build!

Licensed under the MIT License.
