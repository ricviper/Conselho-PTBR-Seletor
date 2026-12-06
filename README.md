# Conselho PT-BR Seletor

Gerenciador de traduções PT-BR para **Thief: The Dark Project Remastered**, criado pelo **Conselho dos Guardiões**.

O objetivo do projeto é permitir que traduções de Fan Missions sejam mantidas como arquivos `.kpf` dentro da pasta `mods\`, sem substituir os arquivos originais das FMs.

## Por que isso existe?

No estado atual do Remaster, a prioridade de carregamento de recursos coloca a Fan Mission ativa acima de mods normais no `mod_path`. Isso impede que uma tradução instalada como mod comum sobrescreva textos da FM.

O Seletor contorna isso ajustando com segurança:

- `mod_path`, para garantir que o KPF da tradução esteja montado;
- `uber_mod_path`, para colocar a tradução acima da Fan Mission ativa.

A configuração é persistente. Você só precisa abrir o Seletor novamente quando quiser trocar de tradução ou voltar a jogar sem tradução de FM.

## Como usar

1. Coloque o Seletor na pasta principal do jogo.
2. Coloque os KPFs de tradução em `mods\`.
3. Abra o Seletor.
4. Escolha a tradução desejada.
5. Clique em **Aplicar seleção** ou **Aplicar e iniciar Thief**.

Para jogar a campanha original ou uma FM sem tradução, escolha:

**Sem tradução de FM**

## Pacotes reconhecidos

O Seletor não lista todos os mods instalados.

Ele só reconhece KPFs que contenham um `translation.json` com a assinatura:

```json
{
  "signature": "PTBR-CDG-TRANSLATION",
  "provider": "Conselho dos Guardiões",
  "type": "fm_translation"
}
```

Isso evita que mods comuns apareçam no Seletor.

## Exemplo de translation.json

```json
{
  "signature": "PTBR-CDG-TRANSLATION",
  "provider": "Conselho dos Guardiões",
  "type": "fm_translation",
  "display_name": "Hammer and Anvil — PT-BR",
  "version": "1.0",
  "author": "Conselho dos Guardiões",
  "fm_id": "workshop:SEU_ID_AQUI",
  "package_id": "HammerAndAnvil_PTBR_CDG",
  "description": "Tradução PT-BR de Hammer and Anvil para Thief Remastered."
}
```

## Comportamento

Ao ativar um pacote como:

`BlackParade_PTBR_CDG.kpf`

o Seletor configura algo equivalente a:

```ini
mod_path kpf:/mods/BlackParade_PTBR_CDG+...
uber_mod_path kpf:/mods/BlackParade_PTBR_CDG+./res+kpf:/ubermod
```

Ao selecionar **Sem tradução de FM**, o `uber_mod_path` volta ao padrão:

```ini
uber_mod_path ./res+kpf:/ubermod
```

O programa preserva outros mods existentes no `mod_path` e remove apenas traduções reconhecidas pelo padrão do Conselho.

## Segurança

Na primeira alteração, o Seletor cria um backup do arquivo de configuração:

`cam_mod.ini.conselho_backup`

O `cam_mod.ini` é localizado automaticamente dentro de `Saved Games`.

## Estado atual

Versão: **0.1.5**

Funcionalidades atuais:

- detecção automática do `cam_mod.ini`;
- leitura de KPFs assinados;
- seleção persistente;
- ativação e desativação segura;
- preservação de outros mods;
- exibição de `mod_path` e `uber_mod_path`;
- botão para atualizar a lista de traduções;
- opção de iniciar o jogo após aplicar;
- fechamento automático do Seletor ao iniciar o jogo.

## Futuro

Se a Nightdive alterar a prioridade oficial de carregamento de mods/FMs, os KPFs das traduções continuam válidos dentro de `mods\`. Nesse cenário, o Seletor poderá continuar existindo como uma ferramenta opcional de conveniência.

## Projeto

Conselho dos Guardiões  
Arquivo brasileiro de traduções de Thief
