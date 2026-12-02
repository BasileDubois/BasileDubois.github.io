# basiledubois.com

One page, built by GitHub Pages from the folders in this repository. To change the site, change a file, commit and push.

## Add a paper

1. Copy the folder `_paper-template` into `working-papers/` (or `publications/`, or `work-in-progress/`) and rename it.
2. Open `paper.md` in it and write the title and the abstract.
3. Drop the PDF into the folder. The paper's title becomes a link to it.
4. Optional: drop a graph (`.png`, `.jpg`, `.svg`...) into the folder. It appears under the abstract.
5. Commit and push.

A paper folder looks like this:

```
working-papers/
  my-new-paper/
    paper.md      title, abstract, comments
    MyPaper.pdf   opens when the title is clicked
    figure.png    shown under the abstract, above the comments
```

## What goes in `paper.md`

```markdown
---
title: Title of the paper
coauthors: Jane Doe and John Smith
status: Working paper, 2026
updated: 2026-12-01
---

The abstract.

## Comments

Shown below the graph. Leave the heading out if there is nothing to say.
```

Only `title` is needed. Everything else can be left out:

| Line | What it does |
| --- | --- |
| `coauthors:` | Shown as "with ...". For a link, use quotes: `coauthors: "[Jane Doe](https://janedoe.com)"` |
| `status:` | Any short text: `Working paper, 2026`, `R&R at ...`, `Journal of Finance, 2027` |
| `updated:` | Date of the current draft, as `YYYY-MM-DD`. Puts the paper in **Latest drafts** at the top of the page for 12 months |
| `order:` | `1`, `2`, `3`... pins the paper's position in its section. Papers without it follow, newest draft first |
| `caption:` | A caption under the graph |
| `link:` | Makes the title point somewhere else than the PDF in the folder, for instance the journal's page |

## The address of a paper

Each time you commit, every PDF in a paper folder is copied into `downloads/` under the same file name, and the copy
is added to the commit. `working-papers/banking-under-large-excess-reserves/JMP.pdf` is therefore always online at
`basiledubois.com/downloads/JMP.pdf`.

That is the address the page links to, and the one to print in a paper or in the CV. It does not change when the
folder moves from working papers to publications.

- When you post a new draft, keep the file name (`JMP.pdf` stays `JMP.pdf`).
- Two papers cannot use the same PDF file name, and a paper's PDF cannot have the name of a file already in
  `downloads/` (a slide deck, say). The commit stops and says which files are involved.
- The paper's folder is the reference. If you replace the copy in `downloads/` instead, out of habit, that works too:
  it is carried over to the paper's folder at the next commit.

## Everyday changes

- **New draft of a paper**: replace the PDF in the paper's folder, change `updated:`, commit, push.
- **A paper is accepted**: move its folder into `publications/` and set `status:` to the journal. The Publications
  section appears by itself as soon as it contains a paper, and any section that is empty disappears.
- **Park a project**: move its folder into `dormant-work-in-progress/`. Nothing in that folder goes on the website;
  move the folder back into a section to show it again. If the paper had a PDF, its copy in `downloads/` stays
  online until you delete it.
- **Slides or any file to share by link**: drop it in `downloads/`. It is online at
  `basiledubois.com/downloads/<file name>` and is not linked from the page.
- **CV**: replace `downloads/BDCV.pdf`.
- **Text at the top of the page**: `index.md`.
- **Teaching**: one `.md` per course in `teaching/`, or one folder per course when it comes with files (slides,
  problem sets, exams): put the files next to the `.md` and link them as `[Chapter 1](./file.pdf)`. Start the file
  or folder name with the year; the newest comes first. Add `open: true` at the top of the `.md` to show a course
  unfolded.
- **Name, title, email, section names**: `_config.yml`.

## On a new computer

The automatic copy is done by git on this computer (`_tools/hooks/pre-commit`), so it has to be switched on once in
each fresh copy of the repository: double-click `preview.command` once, or run `git config core.hooksPath _tools/hooks`.
Changes made directly on github.com do not refresh the copies.

## Preview before pushing (optional)

Double-click `preview.command`. It opens the site in the browser and rebuilds it every time a file is saved.
