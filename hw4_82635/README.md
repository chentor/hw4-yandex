Настроить Yandex Cloud CLI командой `yc init`.  
В каталоге нужны свободные 20 ГБ HDD в каждой из зон ru-central1-a, ru-central1-d и ru-central1-e.  
Если SSH-ключа ещё нет, создать его командой `ssh-keygen -t ed25519 -f ~/.ssh/hw4-yandex-v2`.  


```bash
export YC_TOKEN="$(yc iam create-token)"
export YC_CLOUD_ID="$(yc config get cloud-id)"
export YC_FOLDER_ID="$(yc config get folder-id)"
export TF_VAR_ssh_source_cidr="IP/32"

terraform init
terraform plan
terraform apply
terraform output
```


```bash
terraform destroy
```
