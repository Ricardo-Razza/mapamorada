# Sobe o banco (PostgreSQL 17 + PostGIS) neste PC. Rode na raiz do projeto:  .\scripts\iniciar-banco.ps1
# Depois, a API aplica as migracoes sozinha (Flyway) quando voce rodar:  cd mapamorada-api; .\mvnw spring-boot:run
# Para apagar o banco deste PC e comecar do zero (migracao editada, dados bagunçados):  .\scripts\iniciar-banco.ps1 -Zerar

param([switch]$Zerar)

Set-Location (Split-Path $PSScriptRoot -Parent)

docker info *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host "O Docker Desktop nao esta aberto. Abra-o, espere ficar verde e rode de novo." -ForegroundColor Red
    exit 1
}

if ($Zerar) {
    Write-Host "Apagando o banco deste PC (o volume de dados)..." -ForegroundColor Yellow
    docker compose down -v
}

docker compose up -d --wait
if ($LASTEXITCODE -ne 0) {
    Write-Host "O banco nao ficou saudavel. Veja: docker compose logs banco" -ForegroundColor Red
    exit 1
}

Write-Host "Banco no ar em localhost:5432 (banco mapa_morada, usuario morada)." -ForegroundColor Green
Write-Host "Proximo passo: cd mapamorada-api; .\mvnw spring-boot:run"
