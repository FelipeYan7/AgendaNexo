# Guia de instalação: instalar, executar e testar o AgendaNexo

Este guia leva você do zero até o app funcionando no seu computador e no seu celular Android.
Não precisa saber programar: é só seguir na ordem. Os detalhes extras estão no
[README](../README.md).

**Tempo total:** de 1 a 2 horas na primeira vez (a maior parte esperando downloads).
**Você vai precisar de:** um computador com Windows 10/11 (8 GB de RAM ou mais e uns 20 GB livres),
internet e, para a parte do celular, um Android 7.0 ou mais novo no **mesmo Wi-Fi** do computador.

> **Onde digitar os comandos:** no **PowerShell** (menu Iniciar → digite `PowerShell` → Enter).
> Para colar, clique com o **botão direito** dentro da janela e aperte **Enter**. Copie cada bloco
> inteiro.

---

## Parte 1 — Preparar o computador

Instale os programas abaixo **um por vez**. Depois de cada um, **feche o PowerShell e abra de
novo**.

1. **Git** — [git-scm.com/downloads](https://git-scm.com/downloads). Clique em *Next* em todas as
   telas.
2. **Google Chrome** — [google.com/chrome](https://www.google.com/chrome/).
3. **Node.js** — [nodejs.org](https://nodejs.org), botão **LTS**.
4. **Docker Desktop** — [docker.com/products/docker-desktop](https://www.docker.com/products/docker-desktop/).
   Se ele pedir para ativar o **WSL 2**, aceite e **reinicie o computador**. Depois, abra o Docker
   Desktop (pode pular o login) e espere aparecer **"Engine running"**.
5. **Flutter**:
   1. Em [docs.flutter.dev/get-started/install](https://docs.flutter.dev/get-started/install),
      escolha **Windows → Web** e baixe o `.zip`.
   2. Crie a pasta `C:\dev` e extraia o zip dentro dela (fica `C:\dev\flutter`).
   3. Menu Iniciar → digite *variáveis de ambiente* → **Editar as variáveis de ambiente para sua
      conta** → clique em **Path** → **Editar** → **Novo** → digite `C:\dev\flutter\bin` → **OK**,
      **OK**.

**Confira se tudo instalou** (abra um PowerShell novo; cada comando deve mostrar uma versão):

```powershell
git --version
```
```powershell
node --version
```
```powershell
docker --version
```
```powershell
flutter --version
```

✅ **Deu certo** se nenhum disser *"não é reconhecido"*. O `flutter --version` deve mostrar
`Flutter 3.50` ou mais. O primeiro `flutter` pode demorar alguns minutos.

---

## Parte 2 — Baixar e configurar o projeto

**1. Baixar o projeto do GitHub:**

```powershell
mkdir C:\projetos -Force; cd C:\projetos
```
```powershell
git clone https://github.com/FelipeYan7/AgendaNexo.git
```
```powershell
cd AgendaNexo
```

> A partir daqui, **todos** os comandos são na pasta `C:\projetos\AgendaNexo`. Se fechar o
> PowerShell, abra de novo e digite `cd C:\projetos\AgendaNexo`.

**2. Baixar as bibliotecas do app** (espere aparecer `Got dependencies!`):

```powershell
flutter pub get
```

**3. Ligar o banco de dados local** (com o Docker Desktop aberto e "Engine running"):

```powershell
npx supabase start
```

- Se perguntar `Ok to proceed? (y)`, digite `y` e Enter.
- ⏳ A **primeira vez demora** (5 a 20 minutos).
- ✅ **Deu certo** quando aparecer `Started supabase local development setup`.

**4. Criar a configuração do app** (um comando só; copie a linha inteira):

```powershell
$s = npx supabase status -o json | ConvertFrom-Json; [IO.File]::WriteAllText("$PWD\env\web.json", ([ordered]@{ SUPABASE_URL = 'http://127.0.0.1:54321'; SUPABASE_PUBLISHABLE_KEY = $s.PUBLISHABLE_KEY; GOOGLE_WEB_CLIENT_ID = '' } | ConvertTo-Json))
```

✅ Para conferir, rode `Get-Content env\web.json`: a chave deve começar com `sb_publishable_`.

---

## Parte 3 — Usar o app no computador (Chrome)

```powershell
flutter run -d chrome --web-port 8765 --dart-define-from-file=env/web.json
```

⏳ Espere cerca de 1 minuto: o Chrome abre sozinho com o AgendaNexo. **Não feche o PowerShell**
enquanto estiver usando.

**Entrar:** use a conta de demonstração, que já vem com pacientes e agenda fictícios:

- E-mail: `demo@exemplo.test`
- Senha: `Demo2026` (é uma senha de teste que só existe no seu computador)

**Quer criar a sua conta?** Toque em **Criar conta** e use um e-mail inventado, como
`seunome@exemplo.test`. O **código de confirmação** não vai para um e-mail de verdade: abra
http://127.0.0.1:54324 (Mailpit), clique na mensagem e copie o código para o app.

**Para parar:** no PowerShell do app, aperte `q`. Para desligar o banco: `npx supabase stop`.

**Em outro dia:** abra o Docker Desktop → `cd C:\projetos\AgendaNexo` → `npx supabase start` → o
`flutter run` acima.

---

## Parte 4 — Testar no seu celular Android

O celular conversa com o banco que está rodando **no seu computador**, pela rede Wi-Fi.

**1. Receba o APK de teste.** A equipe do projeto envia o arquivo `AgendaNexo-teste.apk`.
(Se preferir gerar você mesmo, veja a seção 7 do [README](../README.md#7-executar-no-android): é
preciso instalar o JDK e o Android SDK.)

**2. Deixe o computador acessível ao celular** (uma vez só):

- Configurações do Windows → **Rede e Internet** → **Wi-Fi** → clique na sua rede → em *Tipo de
  perfil de rede*, escolha **Rede privada**.
- Abra o PowerShell **como administrador** (botão direito no ícone → *Executar como
  administrador*) e rode:

```powershell
New-NetFirewallRule -DisplayName "AgendaNexo Supabase local (teste)" -Direction Inbound -Protocol TCP -LocalPort 54321 -Action Allow -Profile Private
```

**3. Descubra o endereço do computador:** rode `ipconfig` e anote o **Endereço IPv4** da parte
**Wi-Fi** (algo como `192.168.0.15`).

**4. Instale e teste:** siga o [roteiro de teste Android](roteiro-teste-android.md). Ele explica
como instalar o APK, conectar ao servidor (o endereço do passo 3) e o que testar, item por item.

---

## Parte 5 — Relatar problemas

Preencha a **ficha de resultado** que está no fim do
[roteiro de teste Android](roteiro-teste-android.md#5-ficha-de-resultado) e envie com os prints.
Para problemas no computador, envie:

- o que você estava fazendo (qual parte e qual passo deste guia);
- a **mensagem de erro completa** (copie o texto do PowerShell ou tire um print);
- a saída deste comando:

```powershell
flutter doctor -v
```

Antes, dê uma olhada na tabela de [problemas comuns](../README.md#10-problemas-comuns-e-soluções)
do README: os erros mais frequentes (Docker fechado, porta ocupada, comando "não reconhecido")
estão lá com a solução.

> **Lembrete de privacidade:** use **somente dados inventados**. Nunca cadastre pacientes ou
> pessoas reais nos testes.
