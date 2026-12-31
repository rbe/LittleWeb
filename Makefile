# You need make, Podman and podman-compose.
# macOS: brew install podman podman-compose && podman machine init && podman machine start

# podman compose is only a wrapper and would prefer docker-compose if it is installed
export PODMAN_COMPOSE_PROVIDER := podman-compose
export PODMAN_COMPOSE_WARNING_LOGS := false

APP_IMAGE := localhost/ruby-fcgiwrap:latest
NGINX_IMAGE := localhost/ruby-nginx:latest

.PHONY: help clean build test run stop

help:
	@echo "make build   build the images"
	@echo "make test    run the tests in a container"
	@echo "make run     start everything in the background"
	@echo "make stop    stop everything and delete the containers"
	@echo "make clean   stop, and delete the images too. The database in db/ stays."

build:
	podman build --tag $(APP_IMAGE) --file containers/ruby-fcgiwrap/Containerfile src
	podman build --tag $(NGINX_IMAGE) containers/ruby-nginx

test: build
	podman run --rm --volume "$(CURDIR)/src:/home/rbe/cgi-bin:ro" $(APP_IMAGE) ruby test/security_test.rb

# Without --force-recreate, existing containers would keep their old image
run: build
	podman compose up --detach --force-recreate
	@echo "LittleWeb: http://localhost:8080/Gallimaufry/"
	@echo "Mails:     http://localhost:8025"
	@echo "Messages:  podman compose logs --follow"

stop:
	podman compose down

clean: stop
	podman rmi --force --ignore $(APP_IMAGE) $(NGINX_IMAGE)
