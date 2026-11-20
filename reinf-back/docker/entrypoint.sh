#!/bin/sh
set -e

#On error no such file entrypoint.sh, execute in terminal - dos2unix .docker/entrypoint.sh
composer install --no-scripts

php artisan storage:link
php artisan config:clear
php artisan cache:clear
php artisan route:clear
php artisan view:clear

# php artisan key:generate --force
php artisan jwt:secret
chmod -R 777 storage bootstrap

# php artisan migrate --seed --force


echo "-----------------------"
echo "-----------------------"
echo "INSTALAÇÃO FINALIZADA. ACESSO O SISTEMA EM: ??????"
echo "-----------------------"
echo "-----------------------"

#docker-entrypoint php-fpm
/usr/bin/supervisord -nc /etc/supervisor/conf.d/worker.conf
