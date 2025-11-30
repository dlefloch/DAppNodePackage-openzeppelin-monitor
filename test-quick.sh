#!/bin/bash
# Quick validation test for OpenZeppelin Monitor DAppNode Package

set -e

echo "=========================================="
echo "OpenZeppelin Monitor - Quick Test"
echo "=========================================="
echo ""

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

PASS=0
FAIL=0

# Helper functions
pass() {
    echo -e "${GREEN}✓${NC} $1"
    PASS=$((PASS + 1))
}

fail() {
    echo -e "${RED}✗${NC} $1"
    FAIL=$((FAIL + 1))
}

warn() {
    echo -e "${YELLOW}⚠${NC} $1"
}

# Test 1: Check required files exist
echo "1. Checking required files..."
for file in Dockerfile docker-compose.yml dappnode_package.json setup-wizard.yml entrypoint.sh README.md; do
    if [ -f "$file" ]; then
        pass "$file exists"
    else
        fail "$file missing"
    fi
done
echo ""

# Test 2: Validate JSON files
echo "2. Validating JSON syntax..."
if command -v jq &> /dev/null; then
    if jq . dappnode_package.json > /dev/null 2>&1; then
        pass "dappnode_package.json is valid JSON"
    else
        fail "dappnode_package.json is invalid JSON"
    fi
else
    warn "jq not installed, skipping JSON validation"
fi
echo ""

# Test 3: Validate docker-compose.yml
echo "3. Validating docker-compose.yml..."
if command -v docker-compose &> /dev/null; then
    if docker-compose config > /dev/null 2>&1; then
        pass "docker-compose.yml is valid"
    else
        fail "docker-compose.yml is invalid"
    fi
else
    warn "docker-compose not installed, skipping validation"
fi
echo ""

# Test 4: Check entrypoint.sh
echo "4. Checking entrypoint.sh..."
if [ -f entrypoint.sh ]; then
    if [ -x entrypoint.sh ]; then
        pass "entrypoint.sh is executable"
    else
        warn "entrypoint.sh is not executable (will be fixed in Docker build)"
        chmod +x entrypoint.sh
        pass "Fixed: entrypoint.sh now executable"
    fi

    if bash -n entrypoint.sh 2>/dev/null; then
        pass "entrypoint.sh syntax is valid"
    else
        fail "entrypoint.sh has syntax errors"
    fi
else
    fail "entrypoint.sh not found"
fi
echo ""

# Test 5: Check configuration templates
echo "5. Checking configuration templates..."
TEMPLATES=(
    "config-templates/networks/ethereum_mainnet.json.template"
    "config-templates/monitors/example_monitor.json.template"
    "config-templates/triggers/slack.json.template"
    "config-templates/triggers/discord.json.template"
    "config-templates/triggers/telegram.json.template"
    "config-templates/triggers/email.json.template"
)

for template in "${TEMPLATES[@]}"; do
    if [ -f "$template" ]; then
        pass "$(basename $template) exists"
    else
        fail "$(basename $template) missing"
    fi
done
echo ""

# Test 6: Check documentation
echo "6. Checking documentation..."
for doc in README.md docs/USAGE.md docs/CONFIGURATION.md docs/TESTING.md docs/LOCAL-TESTING.md; do
    if [ -f "$doc" ]; then
        pass "$doc exists"
    else
        fail "$doc missing"
    fi
done
echo ""

# Test 7: Check package metadata
echo "7. Validating package metadata..."
if command -v jq &> /dev/null && [ -f dappnode_package.json ]; then
    PKG_NAME=$(jq -r '.name' dappnode_package.json 2>/dev/null)
    PKG_VERSION=$(jq -r '.version' dappnode_package.json 2>/dev/null)
    PKG_UPSTREAM=$(jq -r '.upstreamVersion' dappnode_package.json 2>/dev/null)

    if [ "$PKG_NAME" == "openzeppelin-monitor.dnp.dappnode.eth" ]; then
        pass "Package name: $PKG_NAME"
    else
        fail "Invalid package name: $PKG_NAME"
    fi

    if [ -n "$PKG_VERSION" ] && [ "$PKG_VERSION" != "null" ]; then
        pass "Package version: $PKG_VERSION"
    else
        fail "Invalid package version"
    fi

    if [ -n "$PKG_UPSTREAM" ] && [ "$PKG_UPSTREAM" != "null" ]; then
        pass "Upstream version: $PKG_UPSTREAM"
    else
        fail "Invalid upstream version"
    fi
fi
echo ""

# Test 8: Check Docker availability
echo "8. Checking Docker..."
if command -v docker &> /dev/null; then
    pass "Docker is installed"
    DOCKER_VERSION=$(docker --version)
    echo "   $DOCKER_VERSION"
else
    fail "Docker is not installed"
    echo "   Install Docker to build the package"
fi
echo ""

# Test 9: Check dappnodesdk availability
echo "9. Checking DAppNode SDK..."
if command -v dappnodesdk &> /dev/null; then
    pass "dappnodesdk is installed"
    SDK_VERSION=$(dappnodesdk --version 2>&1 | head -1)
    echo "   Version: $SDK_VERSION"
else
    warn "dappnodesdk not found in PATH"
    if command -v npx &> /dev/null; then
        pass "Can use: npx @dappnode/dappnodesdk"
    else
        fail "Neither dappnodesdk nor npx is available"
    fi
fi
echo ""

# Test 10: Check for avatar
echo "10. Checking package icon..."
if [ -f avatar.png ]; then
    pass "Package icon exists (avatar.png)"
    SIZE=$(wc -c < avatar.png)
    if [ $SIZE -gt 500 ]; then
        pass "Icon file size: $SIZE bytes (looks valid)"
    else
        warn "Icon file size: $SIZE bytes (might be placeholder)"
    fi
else
    warn "Package icon not found (avatar.png)"
    echo "   DAppNode SDK requires avatar.png"
fi
echo ""

# Summary
echo "=========================================="
echo "Test Summary"
echo "=========================================="
echo -e "${GREEN}Passed:${NC} $PASS"
echo -e "${RED}Failed:${NC} $FAIL"

if [ $FAIL -eq 0 ]; then
    echo ""
    echo -e "${GREEN}All tests passed!${NC}"
    echo ""
    echo "Next steps:"
    echo "  1. Build package: npx @dappnode/dappnodesdk build"
    echo "  2. Test locally: ./test-local.sh"
    echo "  3. See docs/TESTING.md for complete testing guide"
    exit 0
else
    echo ""
    echo -e "${RED}Some tests failed. Please fix the issues above.${NC}"
    exit 1
fi
