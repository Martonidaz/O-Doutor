# Regras da main. Em repositório público, não custam nada.
resource "github_repository_ruleset" "main" {
  name        = "proteger-main"
  repository  = github_repository.jogo.name
  target      = "branch"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["~DEFAULT_BRANCH"]
      exclude = []
    }
  }

  # O administrador (papel 5) continua podendo enviar direto para a main.
  bypass_actors {
    actor_id    = 5
    actor_type  = "RepositoryRole"
    bypass_mode = "always"
  }

  rules {
    deletion         = true # ninguém apaga a main
    non_fast_forward = true # ninguém reescreve o histórico dela

    # Só existe quando exigir_pipeline é true: liga o pipeline de dados à main.
    dynamic "required_status_checks" {
      for_each = var.exigir_pipeline ? [1] : []

      content {
        required_check {
          context        = "dbt build"
          integration_id = 15368 # o GitHub Actions
        }
      }
    }
  }
}
