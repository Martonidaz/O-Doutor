# Adota o repositório que já existe, em vez de tentar criar outro.
import {
  to = github_repository.jogo
  id = var.repositorio
}

# Os valores copiam o que está no GitHub hoje. Mudar uma linha aqui muda lá.
resource "github_repository" "jogo" {
  name        = var.repositorio
  description = "Jogo 3D no sertão de 1878, em que cada consulta é um teorema de Bayes."
  visibility  = "public"

  has_issues   = true
  has_projects = true
  has_wiki     = false

  # Duas travas contra apagar o repositório por engano.
  archive_on_destroy = true

  lifecycle {
    prevent_destroy = true
  }
}
