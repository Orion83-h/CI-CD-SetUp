```sh
# Bucket Name
"trivy-reports-fj6v9d81"
```

```sh
# Initialize Terraform
terraform init

# Generate and save execution plan
terraform plan -out=tfplan

# Review saved plan
terraform show tfplan

# Apply saved plan
terraform apply tfplan
```

```sh
chmod 400 /home/cicero/AccessKey/key-pair.pem

ssh -i /home/cicero/AccessKey/key-pair.pem ubuntu@54.234.218.194
```