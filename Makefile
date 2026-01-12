.PHONY: tree
tree:
	@find . -maxdepth 4 -type f | sort

.PHONY: local-backstage
local-backstage:
	cd platform/backstage && docker compose up --build

.PHONY: lint
lint:
	@echo "Add your lint targets here"
