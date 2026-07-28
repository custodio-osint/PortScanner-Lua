local socket = require("socket")

-- ===== CONFIGURAÇÕES =====
local host = arg[1] or "127.0.0.1" 
local porta_inicial = tonumber(arg[2]) or 1
local porta_final   = tonumber(arg[3]) or 1024
local timeout       = 0.5    

-- ===== FUNÇÃO PRINCIPAL =====
local function escanear_porta(host, porta)
  
  local conexao = socket.tcp()

  conexao:settimeout(timeout)

  local sucesso, erro = conexao:connect(host, porta)

  conexao:close()

  return sucesso ~= nil
end

-- ===== EXECUÇÃO =====
print(string.format("Escaneando %s (portas %d a %d)...\n", host, porta_inicial, porta_final))

local portas_abertas = {}

for porta = porta_inicial, porta_final do
  local aberta = escanear_porta(host, porta)

  if aberta then
    print(string.format("[ABERTA]  Porta %d", porta))
    table.insert(portas_abertas, porta)
  end

end

print("\n===== RESULTADO =====")
if #portas_abertas == 0 then
  print("Nenhuma porta aberta encontrada no intervalo testado.")
else
  print(string.format("%d porta(s) aberta(s): %s", #portas_abertas, table.concat(portas_abertas, ", ")))
end
