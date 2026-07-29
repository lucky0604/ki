LUA ?= $(shell test -x /opt/homebrew/opt/lua@5.4/bin/lua && echo /opt/homebrew/opt/lua@5.4/bin/lua || command -v lua)
LUAJIT ?= $(shell command -v luajit 2>/dev/null || echo /opt/homebrew/opt/luajit/bin/luajit)
BUSTED ?= $(shell test -x "$(HOME)/.luarocks/bin/busted" && echo "$(HOME)/.luarocks/bin/busted" || command -v busted)
LUACHECK ?= $(shell test -x "$(HOME)/.luarocks/bin/luacheck" && echo "$(HOME)/.luarocks/bin/luacheck" || command -v luacheck)
LUACOV ?= $(shell test -x "$(HOME)/.luarocks/bin/luacov" && echo "$(HOME)/.luarocks/bin/luacov" || command -v luacov)
WOWLUA_LS ?= tools/bin/wowlua_ls
VERSION ?= 0.1.0-dev
AUTHOR ?= ki contributors
RETAIL_INTERFACE ?= 120007
PTR_INTERFACE ?= 120100

.PHONY: bootstrap install-wowlua-ls tools-check format format-check lint wowlua-check unit-smoke test coverage
.PHONY: compliance toc-validate simulate snapshots trace-tests property-tests
.PHONY: package-retail package-ptr checksums zip-verify reproducible-build wowless-smoke verify clean

bootstrap:
	@scripts/bootstrap.sh

install-wowlua-ls:
	@scripts/install_wowlua_ls.sh

tools-check:
	@command -v $(LUA) >/dev/null
	@test -x "$(LUAJIT)"
	@test -x "$(BUSTED)"
	@test -x "$(LUACHECK)"
	@test -x "$(LUACOV)"
	@test -x "$(WOWLUA_LS)"
	@command -v stylua >/dev/null
	@command -v zip >/dev/null
	@command -v unzip >/dev/null
	@command -v shasum >/dev/null

format:
	stylua Bootstrap.lua Core Domain Adapters Classes Presentation UI Locales Simulator config scripts tests

format-check:
	stylua --check Bootstrap.lua Core Domain Adapters Classes Presentation UI Locales Simulator config scripts tests

lint:
	$(LUACHECK) Bootstrap.lua Core Domain Adapters Classes Presentation UI Locales Simulator config scripts tests

wowlua-check:
	$(WOWLUA_LS) check .

unit-smoke:
	$(LUA) tests/run.lua
	"$(LUAJIT)" tests/run.lua

test:
	$(BUSTED) --verbose tests/unit

coverage:
	$(BUSTED) --coverage tests/unit
	$(LUACOV)
	$(LUA) scripts/check_coverage.lua 85

compliance:
	$(LUA) scripts/validate_compliance.lua
	@if $(LUA) scripts/validate_compliance.lua tests/fixtures/compliance >/dev/null 2>&1; then \
		echo "compliance fixture unexpectedly passed" >&2; \
		exit 1; \
	else \
		echo "compliance negative fixture rejected"; \
	fi

toc-validate:
	$(LUA) scripts/validate_module_manifest.lua retail
	$(LUA) scripts/validate_module_manifest.lua ptr
	$(LUA) scripts/validate_module_manifest.lua i0

simulate:
	@test -n "$(SCENARIO)" || (echo "SCENARIO is required" >&2; exit 2)
	$(LUA) scripts/simulate.lua --scenario "$(SCENARIO)" --format summary

snapshots:
	$(LUA) scripts/run_scenarios.lua

trace-tests:
	$(BUSTED) --verbose tests/unit/trace_importer_spec.lua tests/unit/simulator_spec.lua

property-tests:
	$(LUA) tests/property/phase1_property.lua
	"$(LUAJIT)" tests/property/phase1_property.lua

package-retail:
	$(LUA) scripts/package.lua --channel retail --interface $(RETAIL_INTERFACE) --version $(VERSION) --author "$(AUTHOR)"

package-ptr:
	$(LUA) scripts/package.lua --channel ptr --interface $(PTR_INTERFACE) --version $(VERSION) --author "$(AUTHOR)"

checksums: package-retail package-ptr
	shasum -a 256 \
		dist/ki-$(VERSION)-retail-$(RETAIL_INTERFACE).zip \
		dist/ki-$(VERSION)-ptr-$(PTR_INTERFACE).zip \
		> dist/SHA256SUMS

zip-verify: checksums
	$(LUA) scripts/verify_zip.lua dist/ki-$(VERSION)-retail-$(RETAIL_INTERFACE).zip
	$(LUA) scripts/verify_zip.lua dist/ki-$(VERSION)-ptr-$(PTR_INTERFACE).zip

reproducible-build:
	$(LUA) scripts/package.lua --channel retail --interface $(RETAIL_INTERFACE) --version $(VERSION) --dist dist/repro-a
	$(LUA) scripts/package.lua --channel retail --interface $(RETAIL_INTERFACE) --version $(VERSION) --dist dist/repro-b
	cmp dist/repro-a/ki-$(VERSION)-retail-$(RETAIL_INTERFACE).zip dist/repro-b/ki-$(VERSION)-retail-$(RETAIL_INTERFACE).zip
	@echo "reproducible build ok"

wowless-smoke:
	@scripts/wowless_smoke.sh

verify: tools-check format-check lint wowlua-check unit-smoke test coverage property-tests snapshots trace-tests compliance toc-validate zip-verify reproducible-build

clean:
	rm -rf dist build
