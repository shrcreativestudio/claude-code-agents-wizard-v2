# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What This Is

A Claude Code agent orchestration system where the main Claude instance acts as an orchestrator managing specialized subagents. Each subagent runs in its own context window for focused task execution.

## Architecture

```
.claude/
├── CLAUDE.md           # Orchestrator behavior instructions
├── agents/
│   ├── coder.md        # Implementation specialist (sonnet)
│   ├── tester.md       # Visual testing with Playwright MCP (sonnet)
│   └── stuck.md        # Human escalation handler (sonnet)
└── skills/
    └── frontend-aesthetics/  # Design guidance skill
```

**Orchestrator (main Claude)**: 200k context, manages todos, delegates one task at a time

**Subagents** (invoked via Task tool):
- `coder`: Implements single todo items, escalates errors to stuck agent
- `tester`: Visual verification using Playwright MCP screenshots
- `stuck`: ONLY agent with AskUserQuestion access, handles all escalations

## MCP Configuration

Playwright MCP is configured in `.mcp.json` for visual testing:
```bash
npx @playwright/mcp@latest
```

## Workflow

1. User provides project request
2. Orchestrator creates todo list with TodoWrite
3. For each todo: invoke coder → invoke tester → mark complete
4. Any problem → stuck agent asks human for guidance
5. No fallbacks or workarounds allowed

## Key Rules

- Orchestrator never implements code directly (delegates to coder)
- Every implementation must be tested visually
- Stuck agent is invoked immediately on ANY error/uncertainty
- One todo at a time, sequential execution
- All navigation links must have actual pages (no 404s)
