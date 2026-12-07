# CircuitSide contribution and grading evidence

The repository is public. Use synthetic accounts and trip data in tests and demos. Keep student IDs, passwords, tokens, private email addresses, and signing files out of the repository. Record evidence when the work happens.

## Each person sets up their own laptop

Clone the repository from an account that has push access. If you already have a clone, use that clone and inspect its current state before switching branches.

```powershell
git clone https://github.com/ReddyR1105/circuitside.git
Set-Location circuitside
git remote -v
git config --local user.name "YOUR NAME"
git config --local user.email "YOUR EXACT GITHUB NOREPLY OR VERIFIED EMAIL"
git var GIT_AUTHOR_IDENT
git fetch origin
```

Copy your exact GitHub-provided noreply address from GitHub Settings → Emails, or use an email already verified on your GitHub account. Rohan and Jani must use their own accounts, identities, and credentials. Repository-local configuration avoids changing other projects. Configure identity **before** the first development commit. Git commit authorship and the account that authenticates the push are separate. Verify both.

Publish a real first change, open its commit on GitHub, and verify that the author links to your profile. An unlinked name or avatar is a signal to check the email and author identity. For already published commits, record the discrepancy and discuss a correction with the team. Preserve the shared history unless the team explicitly approves a rewrite.

## Issue → branch → commits → review → test → evidence

1. Take a project issue and record a primary owner, reviewer, required workflow, acceptance criteria, and test plan. Use the issue’s actual number when naming the branch, for example `rohan/12-trip-ui` or `jani/8-trip-rules`.
2. Start from current `origin/main` using `git switch -c YOUR-BRANCH origin/main`. Keep each branch focused. Early coordination changes belong in the shared contract so both laptops use the same interfaces.
3. Inspect `git diff`, stage only relevant files, and commit one coherent change. Include the issue number and action in the subject, for example `#12 Validate trip dates before save`. Use separate, meaningful commits as work evolves. Record actual pairing in the issue or PR. Use a co-author trailer only for genuine joint authorship and with the person's correct verified email.
4. Push from the owner’s laptop with `git push -u origin HEAD`. Link the issue and the evidence in the PR. Open a draft PR early for cross-team dependencies. The other teammate reviews using their own GitHub account and records an actionable review or a verification comment. Use `Closes #N` only when merging that PR actually completes the issue.
5. Merge with a **merge commit** when possible so original commit SHAs and authors stay reachable from `main`. Keep PR links and review evidence. If repository settings require another strategy, preserve original PR commit links and document which merge SHA contains the feature.
6. In the PR and your individual evidence file, record the exact commit SHA, test command or repeatable manual steps, expected and actual behavior, status, and evidence link. If a test is blocked or fails, record that result and open a fix. Label synthetic data and stubs.

Each student owns and explains their work. Keep setup assistance, generated drafts, and real implementation evidence distinct in the history. Record AI assistance in the usage log and disclose what you checked, changed, or rejected. Never create empty, backdated, or proxy commits to manufacture a contribution record.

## End-of-day laptop check

```powershell
git status --short --branch
git var GIT_AUTHOR_IDENT
git log -5 --format="%h | %an <%ae> | %s"
git fetch origin
git log --oneline '@{upstream}..HEAD'
```

The last command lists unpublished commits when the branch already has an upstream. After pushing, obtain a full SHA with `git rev-parse HEAD`, open its GitHub commit page, and check the author’s actual GitHub handle. Preserve issue, PR, and test links in your evidence file. A dated GitHub issue comment or PR update can record progress and blockers between merges.

## Before the final submission

- Open the [main branch history](https://github.com/ReddyR1105/circuitside/commits/main/) and feature PRs in a signed-out browser. Verify instructor-visible links, authentic attribution to both accounts, merged SHAs, reviews, and reproducible evidence. The contributor graph can lag. Use individual commit and PR links as primary evidence.
- Fill the [rubric evidence index](evidence/rubric-index.md) using actual links and observed results. Do a clean clone and install the exact release APK intended for submission. Keep the tested version tied to a tag or commit.
- Put the working source, setup instructions, and AI usage log in the repo. Include or link the tested APK and slides. Confirm the 20–25 minute demo video can play for the instructor. Each teammate should demonstrate and modify an owned behavior, answer an owned lifecycle question, and cover the two topic questions required by the LMS together.
