# Trabalho Final de Linguagens de Programação

UFFS, 2026-2. Grupo: Gustavo da Fonseca Roza, Cauan Mulinari e Pedro Sciesleski.

Interpretador do lambda cálculo simplesmente tipado desenvolvido em aula (Haskell, parser gerado com Happy), completado com os operadores aritméticos, booleanos e relacionais e o `let`, e estendido com **tuplas**.

## Compilar e executar

Requer `ghc` e `happy` (testado com GHC 9.4.7 e Happy 1.20.1.1).

```sh
happy Parser.y
ghc Main.hs
```

O programa é lido da entrada padrão:

```sh
echo "(1, true).1 + 2" | ./Main      # Num 3
./Main < exemplos/tupla_retorno.txt  # Tuple [Num 3,Num 7]
```

Para rodar todos os exemplos:

```sh
for f in exemplos/*.txt; do echo "== $f"; ./Main < "$f"; done
```

A saída é o valor final como árvore de sintaxe abstrata (o `show` da `Expr`). Erros léxicos, sintáticos e de tipo param o programa com uma mensagem, seguida das linhas de `CallStack` que o GHC acrescenta.

O `Main` usa o avaliador de grande passo (`eval`). O de pequeno passo (`step`) pode ser visto pelo GHCi, depois do build, com `execute`, que devolve cada passo da redução:

```
$ ghci Interpreter.hs
ghci> execute (parser (lexer "(1 + 1, 2 + 2).2"))
[Proj (Tuple [Sum (Num 1) (Num 1),Sum (Num 2) (Num 2)]) 2,Proj (Tuple [Num 2,Sum (Num 2) (Num 2)]) 2,Proj (Tuple [Num 2,Num 4]) 2,Num 4]
```

## A linguagem

| Construção | Exemplo | Tipo | Resultado |
|---|---|---|---|
| Inteiros, `+` e `*` | `1 + 2 * 3` | `Int` | `Num 7` |
| Booleanos, `&&`, `\|\|` e `not` | `not false && (false \|\| true)` | `Bool` | `Boolean True` |
| `==` e `<` | `1 + 1 == 2 && 2 < 1` | `Bool` | `Boolean False` |
| `if` | `if 1 < 2 then 10 else 20` | `Int` | `Num 10` |
| Lambda | `\x : Int -> x * x` | `Int -> Int` | `Lam "x" TInt (Mult (Var "x") (Var "x"))` |
| Aplicação | `(\x : Int -> x * x) 5` | `Int` | `Num 25` |
| Ordem superior | `(\f : (Int -> Int) -> f (f 1)) (\x : Int -> x + 1)` | `Int` | `Num 3` |
| `let` | `let x = 2 in x * x` | `Int` | `Num 4` |
| Tupla | `(1 + 1, true)` | `(Int, Bool)` | `Tuple [Num 2,Boolean True]` |
| Projeção | `(1, true).2` | `Bool` | `Boolean True` |
| Tupla como parâmetro | `(\p : (Int, Int) -> p.1 + p.2) (3, 4)` | `Int` | `Num 7` |

- Tipos: `Int`, `Bool`, `T1 -> T2` e `(T1, ..., Tn)`. Na anotação da lambda, um tipo função vai entre parênteses: `\f : (Int -> Int) -> f 1`.
- Variáveis começam com minúscula e seguem com letras, dígitos ou `_`. Palavras reservadas: `true`, `false`, `if`, `then`, `else`, `not`, `let`, `in`, `Int`, `Bool`.
- `==` e `<` comparam inteiros. `&&` e `||` têm curto-circuito.
- Aplicação e `let` são avaliados por nome: o argumento é substituído no corpo sem ser avaliado antes. O `let` não é recursivo.

Precedência, do mais fraco ao mais forte:

| Construção | Associatividade |
|---|---|
| lambda, `if`, `let` | o corpo vai até o fim à direita |
| `\|\|` | à direita |
| `&&` | à direita |
| `==`, `<` | não associativos: `1 < 2 < 3` é erro sintático |
| `+` | à esquerda |
| `*` | à esquerda |
| aplicação, `not` | à esquerda; `not` pega só o átomo seguinte |
| projeção `e.n` | à esquerda: `p.1.2` é `(p.1).2` |

## Tuplas

### Por que tuplas

Escolhemos adicionar tuplas ao interpretador porque a versão base que fizemos em sala só tem valores simples e funções, com as tuplas dá pra juntar dados de tipos diferentes num só lugar e fazer uma função devolver vários valores de uma vez, de um jeito bem natural, sem perder a imutabilidade que é um requisito da programação funcional. Além disso, como as tuplas são tipos produto, elas deixaram a gente praticar as três etapas que o trabalho pedia: a léxica, a sintática e a semântica.

### Sintaxe

- Tupla: `(e1, e2, ..., en)`, com dois ou mais componentes de qualquer tipo. Os componentes são expressões completas, inclusive lambda, `if` e `let`: `(\x : Int -> x + 1, 2)`.
- Projeção: `e.i`, com índice a partir de 1. Liga mais forte que a aplicação (`f p.1` é `f (p.1)`) e encadeia (`p.1.2`). Para projetar o resultado de uma aplicação, usam-se parênteses: `(f x).1`.
- Tipo tupla: `(T1, T2, ..., Tn)`, com tipos completos dentro: `\p : (Int -> Int, Int) -> p.1 p.2`.
- `(e)` continua sendo só parênteses: não há tupla vazia nem de um componente.

### Etapa léxica (`Lexer.hs`)

Dois tokens novos:

- `,` vira `TokComma`.
- Um ponto seguido de dígitos vira um token só, `TokProj n`: `p.12` gera `[TokVar "p", TokProj 12]`. O ponto sozinho não é token, então `(1, 2) . 1` dá `Erro lexico: caracter invalido '.'`.

### Etapa sintática (`Parser.y` e AST)

A AST, em `Lexer.hs`, ganhou dois construtores de expressão e um de tipo:

```haskell
data Expr = ... | Tuple [Expr] | Proj Expr Int
data Ty   = ... | TTuple [Ty]
```

Regras novas na gramática do Happy:

```
Atom  : ...
      | '(' Exp ')'                     { $2 }
      | '(' Exp ',' Exps ')'            { Tuple ($2 : $4) }
      | Atom proj                       { Proj $1 $2 }

Exps  : Exp                             { [$1] }
      | Exp ',' Exps                    { $1 : $3 }

AType : ...
      | '(' Type ',' Types ')'          { TTuple ($2 : $4) }

Types : Type                            { [$1] }
      | Type ',' Types                  { $1 : $3 }
```

A tupla exige pelo menos uma vírgula, por isso `(e)` continua agrupando. A projeção fica em `Atom`, o nível mais forte da gramática, e é recursiva à esquerda, por isso `p.1.2` é `(p.1).2`. A vírgula encerra uma lambda, um `if` ou um `let` dentro da tupla sem precisar de precedência nova. O Happy gera o parser sem conflitos.

### Etapa semântica: tipos (`TypeChecker.hs`)

Uma tupla tem o tipo formado pelos tipos dos componentes, na mesma ordem:

```math
\frac{\Gamma \vdash e_1 : \tau_1 \quad \cdots \quad \Gamma \vdash e_n : \tau_n}{\Gamma \vdash (e_1, \ldots, e_n) : (\tau_1, \ldots, \tau_n)}\ \text{(T-Tupla)}
```

A projeção `e.i` exige que `e` seja uma tupla e que o índice esteja entre 1 e o tamanho dela:

```math
\frac{\Gamma \vdash e : (\tau_1, \ldots, \tau_n) \qquad 1 \le i \le n}{\Gamma \vdash e.i : \tau_i}\ \text{(T-Proj)}
```

Quando uma dessas condições falha, o erro de tipo é um destes:

- `Erro: Índice 3 fora da tupla de 2 elementos`, para `(1, true).3` (vale também para o índice 0);
- `Erro: Projeção exige uma tupla`, para `5.1` ou `(\x : Int -> x).1`.

Como `Ty` deriva `Eq`, dois tipos tupla são iguais quando têm os mesmos componentes na mesma ordem; por isso tuplas funcionam como argumento de lambda, nos ramos do `if` e no `let` sem regra extra. Um argumento de tipo errado dá `Tipo de argumento incorreto. Esperado: TTuple [TInt,TInt] Recebido: TTuple [TInt,TBool]`.

### Etapa semântica: avaliação (`Interpreter.hs`)

Um valor é um número, um booleano, uma lambda ou uma tupla cujos componentes são todos valores.

No pequeno passo (`step`), a tupla reduz o primeiro componente que ainda não é valor, da esquerda para a direita:

```math
\frac{e_j \to e_j'}{(v_1, \ldots, v_{j-1}, e_j, \ldots, e_n) \to (v_1, \ldots, v_{j-1}, e_j', \ldots, e_n)}\ \text{(E-Tupla)}
```

A projeção primeiro reduz a expressão projetada e só escolhe o componente quando a tupla inteira é valor:

```math
\frac{e \to e'}{e.i \to e'.i}\ \text{(E-Proj)} \qquad\qquad (v_1, \ldots, v_n).i \to v_i\ \text{(E-ProjTupla)}
```

No grande passo (`eval`), a tupla avalia todos os componentes e a projeção pega o i-ésimo valor:

```math
\frac{e_1 \Downarrow v_1 \quad \cdots \quad e_n \Downarrow v_n}{(e_1, \ldots, e_n) \Downarrow (v_1, \ldots, v_n)} \qquad\qquad \frac{e \Downarrow (v_1, \ldots, v_n)}{e.i \Downarrow v_i}
```

A substituição (`subst`), usada pela aplicação e pelo `let`, entra em todos os componentes da tupla e na expressão projetada.

## Exemplos

Os programas ficam em `exemplos/`. A saída abaixo é a primeira linha do `./Main`.

### Tuplas

| Arquivo | O que mostra | Saída |
|---|---|---|
| [`tupla`](exemplos/tupla.txt) | componentes de tipos diferentes, avaliados | `Tuple [Num 3,Boolean True,Boolean True]` |
| [`tupla_projecao`](exemplos/tupla_projecao.txt) | projeções de um par guardado em `let` | `Num 20` |
| [`tupla_aninhada`](exemplos/tupla_aninhada.txt) | tupla dentro de tupla e projeção encadeada (`r.1.2`) | `Num 6` |
| [`tupla_argumento`](exemplos/tupla_argumento.txt) | função que recebe um par | `Num 14` |
| [`tupla_retorno`](exemplos/tupla_retorno.txt) | função que devolve um par (menor, maior) | `Tuple [Num 3,Num 7]` |
| [`tupla_funcoes`](exemplos/tupla_funcoes.txt) | tupla de funções, projetadas e aplicadas | `Num 25` |

### Linguagem base

| Arquivo | O que mostra | Saída |
|---|---|---|
| [`multiplicacao`](exemplos/multiplicacao.txt) | `*` antes de `+` | `Num 7` |
| [`if`](exemplos/if.txt) | `if` com `==` na condição | `Num 10` |
| [`aplicacao`](exemplos/aplicacao.txt) | lambda aplicada | `Num 6` |
| [`maximo`](exemplos/maximo.txt) | função de dois argumentos com `if` e `<` | `Num 7` |
| [`ordem_superior`](exemplos/ordem_superior.txt) | função passada como argumento | `Num 20` |
| [`resultado_funcao`](exemplos/resultado_funcao.txt) | aplicação parcial: o resultado é uma lambda | `Lam "y" TInt (Equal (Num 3) (Var "y"))` |
| [`intervalo`](exemplos/intervalo.txt) | `&&` com `<` | `Boolean True` |
| [`ou_exclusivo`](exemplos/ou_exclusivo.txt) | ou exclusivo com `\|\|`, `&&` e `not` | `Boolean False` |
| [`let`](exemplos/let.txt) | `let` com expressão composta | `Num 25` |
| [`let_aninhado`](exemplos/let_aninhado.txt) | `let`s aninhados e sombreamento | `Num 20` |
| [`let_funcao`](exemplos/let_funcao.txt) | funções guardadas em `let` | `Num 8` |
| [`let_ordem_superior`](exemplos/let_ordem_superior.txt) | função que aplica outra duas vezes | `Num 7` |

### Erros

| Arquivo | O que mostra | Saída |
|---|---|---|
| [`erro_lexico`](exemplos/erro_lexico.txt) | `True` com maiúscula | `Main: Erro lexico: nome invalido 'True'` |
| [`erro_lexico_projecao`](exemplos/erro_lexico_projecao.txt) | ponto separado do índice | `Main: Erro lexico: caracter invalido '.'` |
| [`erro_sintatico`](exemplos/erro_sintatico.txt) | `==` não é associativo | `Main: Erro sintatico!` |
| [`erro_sintatico_tupla`](exemplos/erro_sintatico_tupla.txt) | vírgula sobrando na tupla | `Main: Erro sintatico!` |
| [`erro_tipo_soma`](exemplos/erro_tipo_soma.txt) | soma com booleano | `Main: Type error: Erro: Soma exige dois inteiros` |
| [`erro_tipo_mult`](exemplos/erro_tipo_mult.txt) | multiplicação com booleano | `Main: Type error: Erro: Multiplicação exige dois inteiros` |
| [`erro_tipo_if`](exemplos/erro_tipo_if.txt) | condição que não é booleana | `Main: Type error: Erro: a condição do 'if' deve ser Booleana` |
| [`erro_tipo_and`](exemplos/erro_tipo_and.txt) | `&&` com inteiro | `Main: Type error: Erro: E lógico exige dois booleanos` |
| [`erro_tipo_not`](exemplos/erro_tipo_not.txt) | `not 1 < 2` é `(not 1) < 2` | `Main: Type error: Erro: Negação exige um booleano` |
| [`erro_tipo_menor`](exemplos/erro_tipo_menor.txt) | `<` com booleano | `Main: Type error: Erro: Menor que exige dois inteiros` |
| [`erro_tipo_let`](exemplos/erro_tipo_let.txt) | o corpo do `let` usa o tipo da definição | `Main: Type error: Erro: Soma exige dois inteiros` |
| [`erro_tipo_let_recursivo`](exemplos/erro_tipo_let_recursivo.txt) | o `let` não é recursivo | `Main: Type error: Variável não declarada f` |
| [`erro_tipo_projecao_indice`](exemplos/erro_tipo_projecao_indice.txt) | índice fora da tupla | `Main: Type error: Erro: Índice 3 fora da tupla de 2 elementos` |
| [`erro_tipo_projecao`](exemplos/erro_tipo_projecao.txt) | projeção de um número | `Main: Type error: Erro: Projeção exige uma tupla` |
| [`erro_tipo_tupla_argumento`](exemplos/erro_tipo_tupla_argumento.txt) | par de tipo errado como argumento | `Main: Type error: Tipo de argumento incorreto. Esperado: TTuple [TInt,TInt] Recebido: TTuple [TInt,TBool]` |

## Limitações

- Ficam fora das tuplas: tupla vazia e de um componente, desestruturação (`let (a, b) = ...`), pattern matching, `==` entre tuplas e atualização de componente.
- Não há subtração nem divisão, e `==` e `<` só comparam inteiros.
- O `let` não é recursivo, e como argumento de aplicação precisa de parênteses, como a lambda: `f (let x = 1 in x)`.
- `not` é palavra reservada e não é um valor: `f not` é erro sintático; usa-se `\b : Bool -> not b`.
- `1.2` não é um número decimal: é a projeção 2 de `1`, que dá erro de tipo.
- A substituição não evita captura de variáveis. Isso não afeta os programas, porque a avaliação nunca entra no corpo de uma lambda e, por isso, o termo substituído nunca tem variáveis livres.

## Estrutura

- `Lexer.hs`: tokens, AST (`Expr`), tipos (`Ty`) e análise léxica
- `Parser.y`: gramática para o Happy (análise sintática)
- `TypeChecker.hs`: verificação de tipos
- `Interpreter.hs`: substituição e avaliação (grande e pequeno passo)
- `Main.hs`: pipeline `lexer -> parser -> typecheck -> eval`
- `exemplos/`: programas de exemplo
