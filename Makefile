# You need make, Podman and podman-compose.
# macOS: brew install podman podman-compose && podman machine init && podman machine start

# podman compose is only a wrapper and would prefer docker-compose if it is installed
export PODMAN_COMPOSE_PROVIDER := podman-compose
export PODMAN_COMPOSE_WARNING_LOGS := false

IMAGE := localhost/littleweb:latest

.PHONY: help clean build test run stop

help:
	@echo "make build   build the image"
	@echo "make test    run the tests in a container"
	@echo "make run     start everything in the background"
	@echo "make stop    stop everything and delete the containers"
	@echo "make clean   stop, and delete the image too. The database in db/ stays."

build:
	podman build --tag $(IMAGE) --file Containerfile src

test: build
	podman run --rm --volume "$(CURDIR)/src:/app:ro" $(IMAGE) ruby test/security_test.rb

# Without --force-recreate, existing containers would keep their old image
run: build
	podman compose up --detach --force-recreate
	@echo "LittleWeb: http://localhost:8080/Gallimaufry/"
	@echo "Mails:     http://localhost:8025"
	@echo "Messages:  podman compose logs --follow"

stop:
	podman compose down

clean: stop
	podman rmi --force --ignore $(IMAGE)
