set TAG=docker.flexem.com/library/agile_config:1.13.4.0

docker build --rm -f ./Dockerfile -t %TAG% .
docker push %TAG%

pause