local socket = require("socket")

-- ===== CORES (códigos ANSI para o terminal) =====
local VERDE    = "\27[32m"
local VERMELHO = "\27[31m"
local AMARELO  = "\27[33m"
local CIANO    = "\27[36m"
local NEGRITO  = "\27[1m"
local RESET    = "\27[0m"

-- ===== BANNER =====
local function mostrar_banner()
  print(CIANO .. NEGRITO .. [[
   ____            _   ____                  _
  |  _ \ ___  _ __| |_/ ___|  ___ __ _ _ __ | |    _   _  __ _
  | |_) / _ \| '__| __\___ \ / __/ _` | '_ \| |   | | | |/ _` |
  |  __/ (_) | |  | |_ ___) | (_| (_| | | | | |___| |_| | (_| |
  |_|   \___/|_|   \__|____/ \___\__,_|_| |_|_____|\__,_|\__,_|
]] .. RESET)
  print(CIANO .. "        Scanner de portas simples -- fins educacionais" .. RESET)
  print(VERMELHO .. "        Use apenas em máquinas/redes autorizadas!\n" .. RESET)
end

-- ===== FUNÇÃO DE SCAN (o "motor" do projeto) =====
local function escanear_porta(host, porta, timeout)
  local conexao = socket.tcp()
  conexao:settimeout(timeout)
  local sucesso = conexao:connect(host, porta)
  conexao:close()
  return sucesso ~= nil
end

local function escanear_intervalo(host, porta_inicial, porta_final)
  print(string.format("\n%sEscaneando %s (portas %d a %d)...%s\n",
    AMARELO, host, porta_inicial, porta_final, RESET))

  local portas_abertas = {}
  local timeout = 0.5

  for porta = porta_inicial, porta_final do
    local aberta = escanear_porta(host, porta, timeout)
    if aberta then
      print(string.format("%s[ABERTA]%s  Porta %d", VERDE, RESET, porta))
      table.insert(portas_abertas, porta)
    end
  end

  print("\n" .. NEGRITO .. "===== RESULTADO =====" .. RESET)
  if #portas_abertas == 0 then
    print(VERMELHO .. "Nenhuma porta aberta encontrada no intervalo testado." .. RESET)
  else
    print(string.format("%s%d porta(s) aberta(s):%s %s",
      VERDE, #portas_abertas, RESET, table.concat(portas_abertas, ", ")))
  end
end

-- ===== FUNÇÕES AUXILIARES DE INPUT =====
local function ler_texto(mensagem, padrao)
  io.write(mensagem)
  local entrada = io.read()
  if entrada == "" or entrada == nil then
    return padrao
  end
  return entrada
end

local function ler_numero(mensagem, padrao)
  local texto = ler_texto(mensagem, tostring(padrao))
  return tonumber(texto) or padrao
end

-- ===== TELAS DO MENU =====
local function tela_scan_personalizado()
  local host = ler_texto(CIANO .. "Host alvo [127.0.0.1]: " .. RESET, "127.0.0.1")
  local porta_inicial = ler_numero(CIANO .. "Porta inicial [1]: " .. RESET, 1)
  local porta_final   = ler_numero(CIANO .. "Porta final [1024]: " .. RESET, 1024)
  escanear_intervalo(host, porta_inicial, porta_final)
end

local function tela_scan_rapido()
  local host = ler_texto(CIANO .. "Host alvo [127.0.0.1]: " .. RESET, "127.0.0.1")
  -- Portas mais comuns: FTP, SSH, Telnet, SMTP, DNS, HTTP, HTTPS, etc.
  escanear_intervalo(host, 20, 100)
end

-- ===== MENU PRINCIPAL =====
local function menu_principal()
  local rodando = true

  while rodando do
    print(NEGRITO .. "\n===== MENU =====" .. RESET)
    print("1) Scan rápido (portas 20-100)")
    print("2) Scan personalizado (escolher host e portas)")
    print("3) Sair")
    io.write(AMARELO .. "Escolha uma opção: " .. RESET)

    local opcao = io.read()

    if opcao == "1" then
      tela_scan_rapido()
    elseif opcao == "2" then
      tela_scan_personalizado()
    elseif opcao == "3" then
      print(CIANO .. "Até mais!" .. RESET)
      rodando = false
    else
      print(VERMELHO .. "Opção inválida, tente novamente." .. RESET)
    end
  end
end

-- ===== PONTO DE ENTRADA DO PROGRAMA =====
mostrar_banner()
menu_principal()
