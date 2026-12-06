# Notas técnicas

## Ordem de prioridade observada

No `cam_mod.ini` do Thief Remastered:

```ini
; full path search order (highest priority):
; uber_mod_path -> FM dir (if active) -> mod_path -> resname_base...
```

Esse comportamento impede que uma tradução de FM instalada apenas via `mod_path`
sobrescreva recursos que já existem dentro da Fan Mission ativa.

## Estratégia usada

O Seletor:

1. detecta KPFs assinados pelo Conselho;
2. remove traduções do Conselho previamente ativas;
3. preserva outros itens de `mod_path`;
4. adiciona o KPF selecionado ao `mod_path`;
5. adiciona o mesmo KPF ao topo do `uber_mod_path`;
6. confirma os valores gravados;
7. opcionalmente inicia o jogo.

## Assinatura

Pacotes válidos usam:

`PTBR-CDG-TRANSLATION`

A assinatura deve estar em `translation.json`, na raiz do KPF.
