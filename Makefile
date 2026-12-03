# Obsidian theme release helpers.
#
#   make bump VERSION=x.y.z     set the version in package.json, manifest.json
#                               and versions.json, then commit
#   make release                tag the version in manifest.json, push branch
#                               and tag, and publish a GitHub release with
#                               theme.css and manifest.json attached
#   make release VERSION=x.y.z  bump, then release
#
# Obsidian matches the release tag to manifest.json exactly:
# use "1.2.3", never "v1.2.3".

.PHONY: bump release do-release check-clean

CURRENT := $(shell node -p "require('./manifest.json').version")
BRANCH  := $(shell git rev-parse --abbrev-ref HEAD)

check-clean:
	@git diff --quiet && git diff --cached --quiet || { echo "working tree not clean, commit or stash first"; exit 1; }

bump: check-clean
	@test -n "$(VERSION)" || { echo "usage: make bump VERSION=x.y.z"; exit 1; }
	@case "$(VERSION)" in v*) echo "VERSION must not start with 'v'"; exit 1;; esac
	npm version $(VERSION) --no-git-tag-version
	git add package.json manifest.json versions.json
	git commit -m "$(VERSION)"

release:
ifneq ($(strip $(VERSION)),)
ifneq ($(VERSION),$(CURRENT))
	@$(MAKE) --no-print-directory bump VERSION=$(VERSION)
endif
endif
	@$(MAKE) --no-print-directory do-release VERSION=$$(node -p "require('./manifest.json').version")

do-release: check-clean
	@gh release view $(VERSION) >/dev/null 2>&1 && { echo "release $(VERSION) already exists"; exit 1; } || true
	@git rev-parse -q --verify "refs/tags/$(VERSION)" >/dev/null || git tag -a $(VERSION) -m "$(VERSION)"
	git push origin $(BRANCH) $(VERSION)
	gh release create $(VERSION) theme.css manifest.json --title "$(VERSION)" --verify-tag --generate-notes
