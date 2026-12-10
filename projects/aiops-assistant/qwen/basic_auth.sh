QWEN_USER="qwen-user"
QWEN_PASSWORD=$(openssl rand -hex 16)

echo "Qwen Username: $QWEN_USER"
echo "Qwen Password: $QWEN_PASSWORD"

kubectl create secret generic qwen-basic-auth-credential \
  -n qwen \
  --from-literal=username="$QWEN_USER" \
  --from-literal=password="$QWEN_PASSWORD" \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl label secret qwen-basic-auth-credential \
  -n qwen \
  konghq.com/credential=basic-auth \
  --overwrite
