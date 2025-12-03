#!/bin/bash

# Setup verification script for Claude Code Agent System
# Checks all prerequisites and provides helpful feedback

set -e

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color
BOLD='\033[1m'

# Track if we have any failures
FAILED=0

echo -e "${BOLD}🔍 Checking Claude Code Agent System prerequisites...${NC}\n"

# Check 1: nvm installation
echo -n "Checking for nvm... "
if [ -s "$HOME/.nvm/nvm.sh" ]; then
    echo -e "${GREEN}✅ nvm found${NC}"

    # Load nvm for subsequent checks
    export NVM_DIR="$HOME/.nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
else
    echo -e "${RED}❌ nvm not found${NC}"
    echo -e "${YELLOW}Fix: Install nvm from https://github.com/nvm-sh/nvm${NC}"
    echo -e "${YELLOW}Run: curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.1/install.sh | bash${NC}\n"
    FAILED=1
fi

# Check 2: Node.js version
echo -n "Checking for Node.js... "
if command -v node &> /dev/null; then
    NODE_VERSION=$(node --version)
    echo -e "${GREEN}✅ Node.js $NODE_VERSION found${NC}"

    # Check if version is >= 18
    NODE_MAJOR=$(node --version | cut -d'.' -f1 | sed 's/v//')
    if [ "$NODE_MAJOR" -lt 18 ]; then
        echo -e "${YELLOW}⚠️  Warning: Node.js v18+ recommended, you have v$NODE_MAJOR${NC}"
        echo -e "${YELLOW}Fix: nvm install --lts${NC}\n"
    fi
else
    echo -e "${RED}❌ Node.js not found${NC}"
    echo -e "${YELLOW}Fix: Install Node.js using nvm${NC}"
    echo -e "${YELLOW}Run: nvm install --lts${NC}\n"
    FAILED=1
fi

# Check 3: npm
echo -n "Checking for npm... "
if command -v npm &> /dev/null; then
    NPM_VERSION=$(npm --version)
    echo -e "${GREEN}✅ npm v$NPM_VERSION found${NC}"
else
    echo -e "${RED}❌ npm not found${NC}"
    echo -e "${YELLOW}Fix: npm should come with Node.js. Reinstall Node.js${NC}\n"
    FAILED=1
fi

# Check 4: Playwright MCP access
echo -n "Checking for Playwright MCP... "
if command -v npx &> /dev/null; then
    # Try to get version, suppress stderr and check exit code
    if npx @playwright/mcp@latest --version &> /dev/null; then
        echo -e "${GREEN}✅ Playwright MCP accessible${NC}"
    else
        # It might still work even if --version fails, so just check if npx works
        echo -e "${YELLOW}⚠️  Playwright MCP may need first-time setup${NC}"
        echo -e "${YELLOW}Note: It will be installed on first use by the tester agent${NC}"
    fi
else
    echo -e "${RED}❌ npx not found${NC}"
    echo -e "${YELLOW}Fix: npx should come with npm. Check Node.js installation${NC}\n"
    FAILED=1
fi

# Final summary
echo ""
if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}${BOLD}🎉 All prerequisites met! You're ready to use the agent system.${NC}"
    echo -e "${GREEN}Run 'claude' to start.${NC}\n"
    exit 0
else
    echo -e "${RED}${BOLD}❌ Some prerequisites are missing. Please fix the issues above.${NC}\n"
    echo -e "${YELLOW}Quick fix for missing tools:${NC}"
    echo -e "${YELLOW}1. Install nvm: curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.1/install.sh | bash${NC}"
    echo -e "${YELLOW}2. Restart your terminal${NC}"
    echo -e "${YELLOW}3. Install Node.js: nvm install --lts${NC}"
    echo -e "${YELLOW}4. Run this script again: ./setup.sh${NC}\n"
    exit 1
fi
