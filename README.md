# PortScan-Lua

Um scanner de portas simples em Lua, feito para fins educacionais.

## ⚠️ Aviso importante

Só use este script em máquinas suas ou com autorização explícita
(`localhost`, sua própria rede doméstica, um laboratório próprio, etc).
Escanear redes de terceiros sem permissão pode ser crime em muitos países.

## Pré-requisitos

Você precisa do Lua e da biblioteca **LuaSocket** instalados.

### Instalar no Linux (Debian/Ubuntu)
```bash
sudo apt install lua5.3 luarocks
luarocks install luasocket
```

### Instalar no macOS (com Homebrew)
```bash
brew install lua luarocks
luarocks install luasocket
```

### Instalar no Windows
A forma mais simples é usar o [LuaDist](https://github.com/luadist) ou instalar via
[Scoop](https://scoop.sh/): `scoop install lua luarocks`, depois `luarocks install luasocket`.

## Como rodar

```bash
lua portscan.lua <host> <porta_inicial> <porta_final>
```

### Exemplos

Escanear as portas 1 a 1024 do seu próprio computador:
```bash
lua portscan.lua 127.0.0.1 1 1024
```

Escanear só as portas comuns (ex: 20 a 100):
```bash
lua portscan.lua 127.0.0.1 20 100
```

Se não passar nenhum argumento, ele usa como padrão:
- Host: `127.0.0.1` (localhost, sua própria máquina)
- Portas: `1` a `1024`

## Como funciona (resumo)

1. O script tenta abrir uma conexão TCP em cada porta do intervalo.
2. Se a conexão for bem-sucedida, a porta está **aberta** (tem algo escutando ali).
3. Se falhar (timeout ou recusa), a porta está **fechada** ou **filtrada**.
4. No final, ele lista todas as portas abertas encontradas.

## Próximos passos (para evoluir o projeto)

Depois que este funcionar, algumas ideias para praticar mais:
- Adicionar identificação de serviço (ex: porta 80 = provavelmente HTTP)
- Rodar o scan em paralelo (mais rápido) usando coroutines do Lua
- Salvar os resultados em um arquivo `.txt` ou `.csv`
- Adicionar uma barra de progresso
