# Trabalho Final de Linguagens de Programação

UFFS, 2026-2. Grupo: Gustavo da Fonseca Roza, Cauan Mulinari e Pedro Sciesleski.

Interpretador do lambda cálculo simplesmente tipado desenvolvido em aula (Haskell, parser gerado com Happy), estendido com **tuplas**.

## Funcionalidade: tuplas

Em desenvolvimento. Sintaxe planejada:

- Tupla de dois ou mais elementos: `(1, true, 3 + 4)`
- Projeção, com índice a partir de 1: `(1, true).2`
- Tipo tupla em anotações: `\p : (Int, Bool) -> p.1`

## Estrutura

- `Lexer.hs`: tokens, AST (`Expr`), tipos (`Ty`) e análise léxica
- `Parser.y`: gramática para o Happy (análise sintática)
- `TypeChecker.hs`: verificação de tipos
- `Interpreter.hs`: avaliação (grande e pequeno passo)
- `Main.hs`: pipeline `lexer -> parser -> typecheck -> eval`
- `exemplos/`: programas de exemplo

## Compilar

Requer `ghc` e `happy`.

```sh
happy Parser.y
ghc Main.hs
```

## Executar

O programa é lido da entrada padrão:

```sh
echo "1 + 2" | ./Main
./Main < exemplos/arquivo.txt
```
