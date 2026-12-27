#!/bin/bash

git pull

docker compose pull && docker compose up -d --force-recreate

apt update -y && apt upgrade -y
