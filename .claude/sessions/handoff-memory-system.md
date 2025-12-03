# Handoff: Memory/Context Persistence System

**Created:** December 3, 2025
**From Session:** fervent-matsumoto orchestration improvements
**For Session:** Global memory system setup

---

## Context

Sarah has multiple life/work domains (clients, personal projects, business, finances, home purchasing) and loses context between long Claude Code sessions. We researched solutions and decided on an approach.

## Decision Made (by Plan agent acting as architect)

**Approach:** Enhance existing system, NOT build new infrastructure

**Why NOT other options:**
- wshobson-agents plugins = design specs that would require building vector DB infrastructure (Pinecone/Weaviate), Python code, embedding systems - possible but overkill for this use case
- MCP memory servers = work in Claude Desktop not Claude Code, add complexity
- Building from scratch = unnecessary when 80% already exists with simpler markdown-based system

## What Exists Already

Sarah has a working pattern at `~/Developer/Projects/shr-studio/`:
- `CLAUDE.md` - Business identity context
- `context/` directory with `projects.md`, `financials.md`, `decisions.md`
- `/context-save` and `/context-restore` slash commands

## What's Missing (The 20%)

1. **Global preferences file** - Cross-project preferences that persist everywhere
2. **Domain context templates** - Replicate shr-studio pattern for other domains
3. **Session-end reminder** - Hook to remind to save context

## Implementation Plan

### Task 1: Create Global Preferences File
**Location:** `~/.claude/preferences.md`

```markdown
# Sarah's Preferences (Cross-Project)

## Communication Style
- [Capture preferences as discovered]

## Technical Preferences
- Frontend: React, Tailwind, Figma
- [Add more as discovered]

## Decision Patterns
- [Capture over time]

## Don't Ask Me Again
- [Permanent decisions]
```

This loads automatically for every Claude Code session.

### Task 2: Domain Context Templates
Replicate shr-studio pattern:

```
~/Developer/Projects/
├── shr-studio/          (EXISTS - template)
├── good-uncle/          (ADD context/)
├── home-purchase/       (CREATE)
│   ├── CLAUDE.md
│   └── context/
│       ├── timeline.md
│       ├── decisions.md
│       └── contacts.md
└── [other domains]
```

### Task 3: Session-End Hook (Optional)
Add reminder to run `/context-save` before ending sessions.

## Files to Reference

- `/Users/sarahross/Developer/Projects/shr-studio/CLAUDE.md` - Template for domain CLAUDE.md
- `/Users/sarahross/Developer/Projects/shr-studio/.claude/commands/` - Existing context commands
- `/Users/sarahross/Developer/CLAUDE.md` - Tool orchestration catalog
- `/Users/sarahross/.claude/CLAUDE.md` - Global user settings

## Optional: Make Architect Agent Global

To use the architect agent from any directory, copy it:
```bash
mkdir -p ~/.claude/agents
cp ~/Developer/agents-wizard-v2/fervent-matsumoto/.claude/agents/architect.md ~/.claude/agents/
```

## How to Start This Session

```bash
cd ~/Developer/agents-wizard-v2/fervent-matsumoto
claude
```

Then say:
"Read the handoff at .claude/sessions/handoff-memory-system.md and help me implement the memory system."

**Why this directory?** The agents (architect, coder, tester, reviewer) live here. Working from here gives you access to them while editing global files (`~/.claude/`). Plus the repo stays in sync with origin for updates.

---

## Sources from Research

- [Manage Claude's memory - Claude Code Docs](https://code.claude.com/docs/en/memory)
- [Claude Code: Best practices for agentic coding](https://www.anthropic.com/engineering/claude-code-best-practices)
- [mcp-memory-keeper](https://github.com/mkreyman/mcp-memory-keeper) - evaluated, not recommended
- [claude-mem](https://github.com/hesreallyhim/awesome-claude-code/issues/167) - evaluated, not recommended
