variable "repositorio" {
  description = "Nome do repositório que já existe no GitHub."
  type        = string
  default     = "O-Doutor"
}

variable "exigir_pipeline" {
  description = "Se true, a main só recebe mudanças em que o dbt build passou."
  type        = bool
  default     = false
}
