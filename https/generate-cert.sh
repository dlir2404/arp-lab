#!/bin/sh
# Generate self-signed certificate for HTTPS demo

openssl req -x509 -newkey rsa:4096 -nodes \
  -keyout server-key.pem \
  -out server-cert.pem \
  -days 365 \
  -subj "/CN=10.10.0.10" \
  -addext "subjectAltName=IP:10.10.0.10"

echo "✅ Generated server-cert.pem and server-key.pem"
