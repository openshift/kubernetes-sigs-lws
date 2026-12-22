include Makefile

# Settings every FIPS image must carry. check-payload inspects built binaries
# but cannot detect that these were never set.
FIPS_DOCKERFILES := Dockerfile.ocp Dockerfile.ci
FIPS_REQUIRED    := GOEXPERIMENT=strictfipsruntime GOFIPS140=v1.26.0 -tags=strictfipsruntime,no_openssl CGO_ENABLED=0
FIPS_FORBIDDEN   := boringcrypto crypto/tls/fipsonly

.PHONY: verify-fips
verify-fips:
	@rc=0; \
	for f in $(FIPS_DOCKERFILES); do \
		for s in $(FIPS_REQUIRED); do \
			grep -qF -- "$$s" "$$f" || { echo "FIPS: $$f is missing required setting: $$s"; rc=1; }; \
		done; \
		for s in $(FIPS_FORBIDDEN); do \
			if grep -qF -- "$$s" "$$f"; then echo "FIPS: $$f must not use: $$s"; rc=1; fi; \
		done; \
	done; \
	if [ $$rc -ne 0 ]; then echo "FIPS build settings check failed"; exit 1; fi; \
	echo "FIPS build settings OK"

.PHONY: verify-ocp
verify-ocp: verify-fips manifests
	@if !(git diff --quiet HEAD); then \
		git diff; \
		echo "manifests are out of date, run make manifests"; exit 1; \
	fi

.PHONY: build-ocp
build-ocp: fmt vet
	$(GO_BUILD_ENV) $(GO_CMD) build -ldflags="$(LD_FLAGS)" -o bin/manager cmd/main.go
