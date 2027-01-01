terraform {
  required_version = "~> 1.17"

  required_providers {
    github = {
      source  = "integrations/github"
      version = "~> 6.13"
    }
  }
}

# Sem chave aqui: o provider usa o login do GitHub CLI (gh auth login).
provider "github" {
  owner = "Martonidaz"
}
