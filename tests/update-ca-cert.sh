cd /tmp
curl -k -s -o intermediate.crt https://localhost:15000/intermediates/0
curl -k -s -o root.crt -v https://localhost:15000/roots/0
sudo cat root.crt intermediate.crt > combined_cert.pem

sudo rm root.crt
sudo rm intermediate.crt

sudo echo "export OS_CACERT=/tmp/combined_cert.pem" >> /etc/kolla/admin-openrc.sh

cat /etc/kolla/admin-openrc.sh
