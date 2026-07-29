local socket = require("socket")

-- ===== CORES (códigos ANSI para o terminal) =====
local VERDE    = "\27[32m"
local VERMELHO = "\27[31m"
local AMARELO  = "\27[33m"
local CIANO    = "\27[36m"
local NEGRITO  = "\27[1m"
local RESET    = "\27[0m"

-- ===== NOMES DE SERVIÇOS COMUNS =====
local SERVICOS = {
  [20] = "FTP-DATA", [21] = "FTP", [22] = "SSH", [23] = "Telnet",
  [25] = "SMTP", [53] = "DNS", [80] = "HTTP", [110] = "POP3",
  [143] = "IMAP", [443] = "HTTPS", [445] = "SMB", [587] = "SMTP-TLS",
  [993] = "IMAPS", [995] = "POP3S", [1433] = "MSSQL", [3306] = "MySQL",
  [3389] = "RDP", [5432] = "PostgreSQL", [6379] = "Redis", [8080] = "HTTP-ALT",
  [8443] = "HTTPS-ALT", [27017] = "MongoDB",
}

local function nome_servico(porta)
  return SERVICOS[porta] or "desconhecido"
end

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

-- ===== VALIDAÇÃO DE ENTRADA =====
local function validar_porta(n)
  return type(n) == "number" and n >= 1 and n <= 65535
end

local function validar_host(host)
  -- resolve o host antes de começar; evita ficar tentando por 1000 portas
  -- em um host que nem existe
  local ip = socket.dns.toip(host)
  return ip ~= nil, ip
end

-- ===== MOTOR DE SCAN (agora em paralelo com socket.select) =====
-- Em vez de abrir e fechar uma conexão bloqueante por vez (lento: N portas *
-- timeout), abrimos várias conexões não-bloqueantes de uma vez e usamos
-- socket.select para descobrir quais responderam. Isso reduz um scan de
-- 1000 portas de "minutos" para "poucos segundos".
local function escanear_lote(host, portas, timeout)
  local pendentes = {}   -- socket -> porta
  local sockets = {}
  local abertas = {}

  for _, porta in ipairs(portas) do
    local s = socket.tcp()
    s:settimeout(0)      -- não-bloqueante
    s:connect(host, porta)
    pendentes[s] = porta
    table.insert(sockets, s)
  end

  local limite = socket.gettime() + timeout
  while socket.gettime() < limite and next(pendentes) ~= nil do
    local restante = limite - socket.gettime()
    local _, prontos = socket.select(nil, sockets, math.max(restante, 0))
    for _, s in ipairs(prontos) do
      if pendentes[s] then
        -- getpeername só funciona se a conexão TCP foi de fato estabelecida
        local ok = s:getpeername() ~= nil
        if ok then
          table.insert(abertas, pendentes[s])
        end
        pendentes[s] = nil
      end
    end
    if #prontos == 0 then break end
  end

  for _, s in ipairs(sockets) do s:close() end
  return abertas
end

local function escanear_intervalo(host, porta_inicial, porta_final, salvar_em)
  if not validar_porta(porta_inicial) or not validar_porta(porta_final) then
    print(VERMELHO .. "Portas inválidas. Use valores entre 1 e 65535." .. RESET)
    return
  end
  if porta_inicial > porta_final then
    porta_inicial, porta_final = porta_final, porta_inicial
  end

  local ok, ip = validar_host(host)
  if not ok then
    print(VERMELHO .. "Não foi possível resolver o host: " .. host .. RESET)
    return
  end

  print(string.format("\n%sEscaneando %s (%s) -- portas %d a %d...%s\n",
    AMARELO, host, ip, porta_inicial, porta_final, RESET))

  local TAMANHO_LOTE = 200   -- portas simultâneas por rodada
  local TIMEOUT = 1.0
  local todas_abertas = {}
  local total = porta_final - porta_inicial + 1
  local feitas = 0

  local lote = {}
  for porta = porta_inicial, porta_final do
    table.insert(lote, porta)
    if #lote == TAMANHO_LOTE or porta == porta_final then
      local abertas = escanear_lote(host, lote, TIMEOUT)
      for _, p in ipairs(abertas) do
        print(string.format("%s[ABERTA]%s  Porta %-5d %s(%s)%s",
          VERDE, RESET, p, CIANO, nome_servico(p), RESET))
        table.insert(todas_abertas, p)
      end
      feitas = feitas + #lote
      io.write(string.format("\r%sProgresso: %d/%d portas verificadas%s", AMARELO, feitas, total, RESET))
      io.flush()
      lote = {}
    end
  end
  print()

  table.sort(todas_abertas)

  print("\n" .. NEGRITO .. "===== RESULTADO =====" .. RESET)
  if #todas_abertas == 0 then
    print(VERMELHO .. "Nenhuma porta aberta encontrada no intervalo testado." .. RESET)
  else
    print(string.format("%s%d porta(s) aberta(s):%s", VERDE, #todas_abertas, RESET))
    for _, p in ipairs(todas_abertas) do
      print(string.format("  - %d (%s)", p, nome_servico(p)))
    end
  end

  if salvar_em then
    local arquivo, erro = io.open(salvar_em, "w")
    if not arquivo then
      print(VERMELHO .. "Não foi possível salvar o resultado: " .. tostring(erro) .. RESET)
    else
      arquivo:write(string.format("Scan de %s (%s) -- %s\n", host, ip, os.date()))
      arquivo:write(string.format("Intervalo: %d-%d\n\n", porta_inicial, porta_final))
      if #todas_abertas == 0 then
        arquivo:write("Nenhuma porta aberta encontrada.\n")
      else
        for _, p in ipairs(todas_abertas) do
          arquivo:write(string.format("%d\t%s\n", p, nome_servico(p)))
        end
      end
      arquivo:close()
      print(CIANO .. "Resultado salvo em: " .. salvar_em .. RESET)
    end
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
  local n = tonumber(texto)
  return n or padrao
end

local function ler_sim_nao(mensagem, padrao)
  local texto = ler_texto(mensagem, padrao and "s" or "n")
  return texto:lower() == "s" or texto:lower() == "sim"
end

-- ===== TELAS DO MENU =====
local function tela_scan_personalizado()
  local host = ler_texto(CIANO .. "Host alvo [127.0.0.1]: " .. RESET, "127.0.0.1")
  local porta_inicial = ler_numero(CIANO .. "Porta inicial [1]: " .. RESET, 1)
  local porta_final   = ler_numero(CIANO .. "Porta final [1024]: " .. RESET, 1024)
  local salvar = ler_sim_nao(CIANO .. "Salvar resultado em arquivo? [s/N]: " .. RESET, false)
  local caminho = nil
  if salvar then
    caminho = ler_texto(CIANO .. "Nome do arquivo [resultado.txt]: " .. RESET, "resultado.txt")
  end
  escanear_intervalo(host, porta_inicial, porta_final, caminho)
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
    print("2) Scan personalizado (escolher host, portas e salvar em arquivo)")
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
