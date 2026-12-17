Copy the sanitized configuration and choose a globally unique bucket name:

```sh
cp pmcdn.auto.tfvars.example pmcdn.auto.tfvars
```

Set the following environment variables locally, replacing the placeholders:

```sh
export DIGITALOCEAN_TOKEN="<digitalocean-token>"
export CIVO_TOKEN="<civo-token>"
export SPACES_ACCESS_KEY_ID="<spaces-access-key-id>"
export SPACES_SECRET_ACCESS_KEY="<spaces-secret-access-key>"
export TF_VAR_edgecdnx_project_id="<edgecdnx-project-id>"
export TF_VAR_edgecdnx_api_key="<edgecdnx-api-key>"
```

Never put real credentials in the example files. Local `.env` files, tfvars,
Terraform state, `.tfplan` files, and generated kubeconfigs are ignored because
they may contain credentials. Keep shared configuration in sanitized
`.example` files. Ignore rules do not protect files that are already tracked;
review the staged diff before committing.