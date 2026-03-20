.PHONY: build

build: nexus_build_result.yaml

nexus_build_result.yaml:
	@if [ -f nexus_build_result.yaml ]; then \
		echo "nexus_build_result.yaml already exists, skipping build"; \
	else \
		git submodule update --init --recursive && \
		FOUNDRY_PROFILE=core forge build && \
		FOUNDRY_PROFILE=vaults forge build && \
		printf 'language: solidity\nbuild_targets:\n  - .\ninstallation_script: "git submodule update --init --recursive && FOUNDRY_PROFILE=core forge build && FOUNDRY_PROFILE=vaults forge build"\nrun_test_command: "FOUNDRY_PROFILE=core forge test --match-contract PoCTest -vvv"\ndeveloper_note: ""\nblocking_error: ""\n' > nexus_build_result.yaml; \
	fi
