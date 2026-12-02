# HomeDine E-commerce

A full-stack online store for home dining and kitchenware. The project includes a React storefront, a Node.js/Express API, MongoDB persistence, and an AWS deployment managed with Terraform and Ansible. Nagios monitors the deployed application and server.

## Features

- Browse products and product categories, and view product details.
- Register, sign in, manage a profile, and reset a password.
- Add products to a persistent shopping cart and place orders.
- Use the contact and newsletter features.
- Run the storefront and API locally, or deploy them with Nagios to an Ubuntu EC2 instance.

## Technology

| Area | Technologies |
| --- | --- |
| Frontend | React, Vite, React Router, Axios, Tailwind CSS |
| Backend | Node.js, Express, Mongoose, JWT |
| Database | MongoDB  |
| Infrastructure | AWS, Terraform, Ansible |
| Monitoring | Nagios |

## Run locally

### Prerequisites

- Node.js 22 or later and npm.
- A MongoDB database and connection URI.
- Git.

Clone the repository:

```bash
git clone https://github.com/Soumyosish/HomeDine-Ecommerce.git
cd HomeDine-Ecommerce
```

### Start the backend

In a terminal, install the backend dependencies and create its environment file:

```bash
cd backend
npm ci
cp .env.example .env
```

Edit `backend/.env` and set at least `MONGO_URI` to your MongoDB connection URI and `JWT_SECRET` to a strong, private signing secret. Keep `PORT=5000` and `FRONTEND_URL=http://localhost:5173` for the default local setup.

Password resets and email notifications also need valid mail credentials. The backend mailer reads `EMAIL_SERVICE` (defaults to Gmail), `EMAIL_USER`, and `EMAIL_PASS`; `EMAIL_FROM` is optional.

Start the API:

```bash
npm run dev
```

The API is available at `http://localhost:5000`. Check its database connection at `http://localhost:5000/api/health`.

### Start the frontend

In a second terminal, install the frontend dependencies and create its environment file:

```bash
cd frontend
npm ci
cp .env.example .env
npm run dev
```

Open `http://localhost:5173`. The provided `VITE_API_URL` points to the local API at `http://localhost:5000/api`.

### Frontend checks

Run these commands from the `frontend` directory:

```bash
npm run lint
npm run build
```

## Deploy to AWS

The deployment provisions one Ubuntu 24.04 EC2 instance in a public subnet and associates an Elastic IP with it. Ansible installs Node.js, deploys the frontend and backend as systemd services, and configures Nagios and Apache on that instance. MongoDB remains an external service. Terraform ignores changes to the latest-AMI lookup after the instance is created, so a newer Ubuntu image will not unexpectedly replace the running server.

> **Deployment:**  The frontend (port `4173`) and API (port `5000`) are publicly reachable over HTTP. SSH and the Nagios web interface are restricted to the administrator CIDR. This setup is intended for demonstration and is not a production hosting configuration.

### Prerequisites

- An AWS account with permissions to create EC2, VPC, subnet, internet gateway, route table, security group, and key pair resources.
- AWS credentials configured for the account and region you intend to use.
- AWS CLI (used below to verify the configured AWS identity).
- Terraform, Git, and Ansible installed in a Linux environment. On Windows, use WSL2 with an Ubuntu distribution; Ansible is not supported as a native Windows control machine.
- A MongoDB URI reachable from the EC2 instance.

### 1. Clone the repository and prepare an SSH key

Run the deployment commands from Ubuntu/WSL. For a repository on the Windows `D:` drive, the WSL path will look like:

```bash
cd "/mnt/d/apna college notes/HomeDine-Ecommerce"
```

Create a key pair if you do not already have one for this deployment:

```bash
ssh-keygen -t ed25519 -f ~/.ssh/homedine
chmod 600 ~/.ssh/homedine
```

Terraform uses the public key at `~/.ssh/homedine.pub`; Ansible uses the private key at `~/.ssh/homedine`. Keep the private key secure and never commit it.

Configure AWS credentials using your preferred AWS credential method. You can verify that the AWS CLI is using the intended account with:

```bash
aws sts get-caller-identity
```

### 2. Configure and create the infrastructure

```bash
cd infra/terraform
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`. Set `admin_cidr` to your current public IPv4 address in CIDR form, usually with `/32`, for example:

```hcl
admin_cidr = "YOUR_PUBLIC_IP/32"
```

Replace `YOUR_PUBLIC_IP` with your actual public IPv4 address. Do **not** use the documentation-only address `203.0.113.10`. This CIDR controls SSH and Nagios access through the AWS security group. If your ISP/VPN public IP changes, update this value and apply Terraform; the security-group rules update in place, while the EC2 Elastic IP and application URLs remain unchanged. Nagios still requires its web password. You do not need to rerun Ansible just because this CIDR changes. The SSH public-key path defaults to `~/.ssh/homedine.pub`; set `ssh_public_key_path` if your key is elsewhere.

Initialize Terraform, review the proposed resources, and create them:

```bash
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply
```

Confirm the apply when prompted, then retrieve the instance address:

```bash
terraform output -raw public_ip
```

Keep the Terraform state and `terraform.tfvars` private. Terraform state is required to manage or destroy the resources later.

### 3. Configure Ansible and deploy the application

From `infra/terraform`, move to the Ansible directory and create the local inventory:

```bash
cd ../../ansible
cp inventory.ini.example inventory.ini
```

Edit `inventory.ini`:

- Replace `EC2_PUBLIC_IP` with the `public_ip` returned by Terraform.
- Set `ansible_ssh_private_key_file` to the path of your private key (`~/.ssh/homedine` by default).

Run the playbook:

```bash
ansible-playbook -i inventory.ini deploy.yml
```

The playbook fetches the repository configured in `ansible/deploy.yml`. Push the code you want to deploy to that repository first, or update `app_repository` in the playbook to your own repository.

Ansible prompts for the MongoDB URI, JWT signing secret, and Nagios web password. SMTP settings and the contact-form recipient are optional. Secret prompts do not display the characters as you type. The Nagios/SSH administrator CIDR is managed separately by Terraform.

### 4. Open the deployed services

Terraform outputs the stable Elastic IP and service URLs:

```bash
terraform output -raw public_ip
terraform output -raw frontend_url
terraform output -raw api_health_url
terraform output -raw nagios_url
```

Use the `public_ip` output in `ansible/inventory.ini`. The Elastic IP is also used by the frontend, API health, and Nagios URL outputs.

Sign in to Nagios as `nagiosadmin` with the password supplied to Ansible. The AWS security group limits Nagios access to the configured administrator CIDR, and Apache requires the web password.

#### Verify the deployment

Run these checks from the Ansible directory after the playbook completes:

```bash
cd ../../ansible
ansible -i inventory.ini homedine -m ansible.builtin.ping
ansible -i inventory.ini homedine -b -m ansible.builtin.command -a "systemctl is-active homedine-backend"
ansible -i inventory.ini homedine -b -m ansible.builtin.command -a "systemctl is-active homedine-frontend"
ansible -i inventory.ini homedine -b -m ansible.builtin.command -a "systemctl is-active nagios4"
ansible -i inventory.ini homedine -b -m ansible.builtin.command -a "systemctl is-active apache2"
```

The ping check should return `pong`, and each service check should return `active`. From your WSL terminal, test the publicly reachable frontend and API using the Elastic IP:

```bash
curl -I "$(cd ../infra/terraform && terraform output -raw frontend_url)"
curl "$(cd ../infra/terraform && terraform output -raw api_health_url)"
```

The frontend should return an HTTP success response, and the API health endpoint should return a response. Open the Terraform `nagios_url` output in a browser and sign in as `nagiosadmin`. A Nagios authentication prompt is expected. If Ansible reports an SSH timeout, confirm `ansible_host` in `inventory.ini` matches Terraform's current `public_ip` output and that your current public IP is allowed by `admin_cidr`.

## Monitoring

Nagios monitors the EC2 instance under the host name `homedine-server`. Its configured service checks are:

- HomeDine API
- HomeDine frontend
- CPU load
- Disk usage
- RAM usage
- Ping
- SSH

The API health check expects a successful response from `/api/health`; the endpoint also reports whether MongoDB is connected. To request an immediate check, open the relevant service in Nagios and use its **Re-schedule the next check** action. If you change Nagios configuration in the playbook, apply the configuration by running Ansible again.

## Update or remove the deployment

To deploy the latest code from the repository configured in `ansible/deploy.yml`, update that repository first, then run the Ansible playbook again from `ansible/`:

```bash
ansible-playbook -i inventory.ini deploy.yml
```

The playbook prompts for its deployment settings again and rebuilds/restarts the application services as needed.

To remove the AWS resources and stop EC2 compute charges, use the same Terraform directory and state used to create them:

```bash
cd infra/terraform
terraform destroy
```

Review the plan and confirm the destruction when prompted. This removes the resources managed by this Terraform configuration.

Destroying the deployment also releases its Elastic IP. A later `terraform apply` will allocate a new address, so the URLs will change after a full destroy/recreate cycle. Keeping the same Elastic IP allocated between demonstrations can incur AWS charges.

## Security notes

- Never commit `.env` files, AWS credentials, SSH private keys, `terraform.tfvars`, Terraform state, or `ansible/inventory.ini`.
- Use strong, unique values for `JWT_SECRET` and the Nagios password.
- The demo uses plain HTTP and exposes the storefront and API to the internet. Use HTTPS, restrict network access, and adopt a production-grade hosting and secrets-management setup before serving real users.

## License

ISC
