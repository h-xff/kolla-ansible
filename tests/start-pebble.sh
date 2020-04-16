docker pull letsencrypt/pebble

docker run -d -e "PEBBLE_VA_NOSLEEP=1" -p 5002:5002 -p 14000:14000 -p 15000:15000 -p 8055:8055 letsencrypt/pebble

cd /tmp
curl -k -s -o intermediate.crt https://localhost:15000/intermediates/0
curl -k -s -o root.crt -v https://localhost:15000/roots/0
cat root.crt intermediate.crt > combined_cert.pem

rm root.crt
rm intermediate.crt

echo "export OS_CACERT=/tmp/combined_cert.pem" >> /etc/kolla/admin-openrc.sh

cat /etc/kolla/admin-openrc.sh
