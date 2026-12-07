#!/bin/bash
iptables -I INPUT 1 -m state --state NEW -p tcp --dport 80 -j ACCEPT
netfilter-persistent save || iptables-save > /etc/iptables/rules.v4
apt update
apt install nginx -y