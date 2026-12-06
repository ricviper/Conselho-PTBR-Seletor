# Conselho PT-BR Seletor v0.1.5

Primeira versão pública do **Seletor de Traduções do Conselho dos Guardiões** para *Thief: The Dark Project Remastered*.

## O que ele faz

- detecta traduções PT-BR empacotadas como KPF;
- reconhece apenas pacotes assinados com `PTBR-CDG-TRANSLATION`;
- preserva outros mods instalados;
- ativa a tradução via `mod_path` e `uber_mod_path`;
- permite restaurar rapidamente o estado **Sem tradução de FM**;
- localiza automaticamente o `cam_mod.ini` em `Saved Games`;
- cria backup antes da primeira alteração;
- pode aplicar a tradução e iniciar o jogo;
- fecha automaticamente após iniciar o Thief.

## Instalação

1. Coloque o Seletor na pasta principal do jogo.
2. Coloque os KPFs de tradução em `mods\`.
3. Abra o Seletor.
4. Escolha a tradução desejada.
5. Clique em **Aplicar seleção** ou **Aplicar e iniciar Thief**.

Para jogar a campanha original ou uma FM sem tradução, use **Sem tradução de FM**.

## Compatibilidade futura

As traduções continuam instaladas como KPFs normais em `mods\`. Se a Nightdive corrigir a prioridade de carregamento das FMs no futuro, esses pacotes continuam válidos e poderão ser usados diretamente pelo menu de Mods.

## SHA-256

`9a48ed9f50ab9a188b78617572f293b51e19309e996cf8393bfb8962bebb4449`
