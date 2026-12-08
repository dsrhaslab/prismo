// Slides da defesa da dissertação.
//
// Os gráficos e os logótipos vêm da pasta report (data/ e logos/), pelo que a compilação
// usa a raiz do repositório como raiz do projeto. A partir da raiz:
//   typst compile --root . --font-path presentation/fonts presentation/main.typ presentation.pdf
// Versão com as notas do apresentador na metade direita de cada página (pdfpc, pympress):
//   typst compile --root . --font-path presentation/fonts --input notes=right presentation/main.typ presentation-notas.pdf
//
// Cada slide recebe o conteúdo e, num segundo bloco, as notas: #slide(...)[conteúdo][notas].
// Nas notas, #cue(n)[...] destaca o que dizer no passo n das animações.

#import "theme.typ": *
#import "charts.typ": bars, bar-x, mark, mark-bar, mark-group, component-bars, trace-lines, cpu-stack, reference
#import "diagrams.typ": motivation, content-gap, content-answer, support-matrix, trace-coverage, dedup-intro, architecture, distribution-bar, io-path, io-legend, extension-strip, extension-mini, why-offset, why-hash, why-sequence

// Data da defesa: substituir pela data definitiva.
#let defense = datetime.today()
#let months = (
  "janeiro", "fevereiro", "março", "abril", "maio", "junho",
  "julho", "agosto", "setembro", "outubro", "novembro", "dezembro",
)
#let month-year = [#months.at(defense.month() - 1) #defense.year()]
#let full-date = [#defense.day() de #months.at(defense.month() - 1) de #defense.year()]

#show: deck.with(
  title: "Avaliação Realista de Sistemas de Deduplicação e Compressão de Dados",
  short-title: [Avaliação Realista de Sistemas de Deduplicação e Compressão de Dados],
  author: "Diogo Alexandre Correia Marques",
  short-author: [Diogo Marques],
  date: month-year,
)

// Legenda manual das ferramentas, para os gráficos lado a lado sem legenda própria.
#let tools-legend(..extra) = text(size: 13pt)[
  #box(width: 0.4cm, height: 0.4cm, fill: palette.prismo, baseline: 1pt) Prismo #h(0.5cm)
  #box(width: 0.4cm, height: 0.4cm, fill: palette.fio, baseline: 1pt) FIO #h(0.5cm)
  #box(width: 0.4cm, height: 0.4cm, fill: palette.vdbench, baseline: 1pt) Vdbench
  #for e in extra.pos() [#h(1cm) #text(fill: luma(80), e)]
]

// Rótulo do eixo vertical partilhado por vários gráficos lado a lado, para que todos os
// painéis tenham a mesma estrutura e os títulos fiquem centrados sobre cada gráfico.
#let shared-ylabel(body) = rotate(-90deg, reflow: true, text(size: 12pt, body))

// Cartão numerado das lacunas do "Problema" e das respostas dos "Objetivos", que partilham
// a numeração: número e título, uma miniatura num painel branco, o mecanismo por baixo e,
// no fundo, o efeito (a vermelho nas lacunas, a verde nas respostas).
#let numbered(n, title, visual, detail, effect, good: false, height: 8cm) = block(
  width: 100%,
  height: height,
  fill: palette.soft,
  stroke: 1pt + palette.rule,
  radius: 6pt,
  inset: 12pt,
  {
    grid(
      columns: (auto, 1fr),
      column-gutter: 0.35cm,
      align: horizon,
      text(size: 36pt, weight: "bold", fill: palette.accent, n),
      text(size: 21pt, weight: "bold", title),
    )
    v(0.15cm)
    block(width: 100%, height: 2.75cm, fill: white, radius: 4pt, inset: (x: 8pt, y: 5pt), align(center + horizon, visual))
    v(0.3cm)
    text(size: 15.5pt, detail)
    v(1fr)
    text(size: 16pt, weight: "bold", fill: if good { rgb("#2e7d32") } else { palette.mark })[#sym.arrow.r #effect]
  },
)

// ===========================================================================
// Capa
// ===========================================================================

#plain-slide(title: [Capa])[
  #set par(leading: 0.42em)
  #v(1.1cm)
  #text(size: 35pt, weight: "bold")[Avaliação Realista de Sistemas de \ Deduplicação e Compressão de Dados]
  #v(0.45cm)
  #text(size: 18pt, weight: "bold")[Dissertação de Mestrado em Engenharia Informática]
  #v(0.2cm)
  #line(length: 100%, stroke: 1.3pt + palette.rule)
  #v(0.2cm)
  #set text(size: 16.5pt)
  #set par(leading: 0.7em)
  Diogo Alexandre Correia Marques \
  *Orientador:* João Tiago Medeiros Paulo \
  *Coorientador:* Rui Pedro Esteves Vasques Correia de Oliveira \
  #text(size: 14pt, full-date)

  #v(0.75cm)
  #align(center, grid(
    columns: 2,
    column-gutter: 2.6cm,
    align: horizon,
    stack(
      spacing: 6pt,
      stack(dir: ltr, image("../report/logos/uminho/color/UM.jpg", height: 2.2cm), image("../report/logos/uminho/color/EE.jpg", height: 2.2cm)),
      text(size: 10pt, fill: luma(90))[*Universidade do Minho* \ Escola de Engenharia],
    ),
    image("logos/inesctec.png", height: 1.6cm),
  ))
][
  - Cumprimentar o júri e agradecer a presença.
  - Dissertação orientada pelo Prof. João Paulo e coorientada pelo Rui Oliveira, no INESC TEC.
  - Em uma frase: como avaliar com realismo sistemas de armazenamento que deduplicam e comprimem os dados, e a ferramenta desenvolvida para isso, o *Prismo*.
  - Estrutura: introdução e problema, o Prismo, avaliação experimental, conclusões.
]

// ===========================================================================
// Introdução
// ===========================================================================

#section[Introdução]

#slide(title: [Motivação], steps: 3)[
  #text(size: 20pt)[O armazenamento pesa cada vez mais no desempenho das aplicações]
  #v(0.5cm)
  #align(center, with-step(motivation))
  #v(0.45cm)
  #uncover(3, banner(size: 18pt)[A avaliação só é fiel se a carga se aproximar da de produção])
][
  #cue(1)[
    - As aplicações intensivas em E/S, como a IA e a análise de dados, movimentam volumes enormes, e o armazenamento passou a ser determinante no desempenho.
    - Para ganhar espaço e desempenho, sistemas como o ZFS e o Btrfs deduplicam e comprimem os dados, e as novas interfaces de E/S encurtam o caminho até ao disco.
  ]
  #cue(2)[
    - Antes de adotar ou configurar um sistema destes, mede-se com um _benchmark_: uma carga controlada e reprodutível que toma o lugar das aplicações, sobre o mesmo sistema.
    - É com esses valores que se decide a arquitetura, a interface e a configuração a usar em produção.
  ]
  #cue(3)[
    - A pergunta central: a carga imita a de produção? E o valor medido corresponde ao real?
    - Com tantas otimizações que dependem dos dados, a resposta depende sobretudo do realismo da carga.
    - Transição: primeiro, o que estes sistemas fazem aos dados.
  ]
]

#slide(title: [Deduplicação e Compressão], steps: 3)[
  Sistemas como o ZFS e o Btrfs reduzem os dados antes de os gravar
  #v(0.1cm)
  // alinhado ao topo, para que a primeira definição não mude de posição entre passos
  #grid(
    columns: (1fr, auto),
    align: top,
    [
      #uncover("2-")[- *Deduplicação:* cada bloco repetido é gravado uma só vez]
      #uncover("3-")[- *Compressão:* cada bloco único ocupa menos espaço]
    ],
    uncover(3, callout(size: 16pt)[Menos espaço e escritas, \ mais CPU e memória]),
  )
  #v(0.4cm)
  #align(center, with-step(dedup-intro))
][
  #cue(1)[
    Sem otimizações, cada bloco que a aplicação escreve é gravado no dispositivo: 6 blocos lógicos, 6 físicos.
  ]
  #cue(2)[
    - Deduplicação: calcula-se a assinatura (_hash_) de cada bloco e consulta-se um índice. Se já existe, guarda-se só um apontador: 6 blocos lógicos, 4 físicos.
    - _Inline_ (no caminho crítico, como no ZFS) ou _offline_ (em segundo plano, como no Btrfs com o bees).
    - Índice completo ou parcial. O parcial só retém os blocos recentes, logo depende de _quando_ as repetições acontecem, e não só de quantas são.
  ]
  #cue(3)[
    - Compressão: aplicada aos blocos únicos. A redução depende da redundância interna (entropia): A reduz 50%, B é incompressível.
    - O preço: CPU e memória para o índice, as _caches_ e os algoritmos.
    - Transição: o ganho destas técnicas depende dos dados. Além do conteúdo, mudou também o caminho que os pedidos percorrem até ao disco.
  ]
]

#slide(title: [Interfaces de E/S])[
  #grid(
    columns: (1fr, 1fr, 1fr, 1fr),
    column-gutter: 0.5cm,
    ..(
      ("POSIX", "posix", [síncrona \ um pedido de cada vez]),
      ("libaio", "aio", [assíncrona, em lotes \ só com `O_DIRECT`]),
      ("io_uring", "uring", [assíncrona \ anéis partilhados]),
      ("SPDK", "spdk", [espaço de utilizador \ sem _kernel_]),
    ).map(((name, kind, detail)) => card(name)[
      #align(center, io-path(kind))
      #v(0.1cm)
      #show raw: set text(size: 12pt)
      #align(center, text(size: 13pt, fill: luma(60), detail))
    ]),
  )
  #v(0.3cm)
  #align(center, io-legend())
  #v(0.3cm)
  #box(
    width: 100%,
    height: 0.8cm,
    radius: 6pt,
    fill: gradient.linear(luma(235), palette.callout),
    grid(
      columns: (1fr, 1fr),
      rows: 0.8cm,
      align: (left + horizon, right + horizon),
      pad(left: 12pt, text(size: 15pt)[mais simples e portável]),
      pad(right: 12pt, text(size: 15pt)[mais rápida e exigente #sym.arrow.r]),
    ),
  )
][
  - Além do conteúdo, mudou também o caminho que os pedidos percorrem até ao disco. Para fugir aos custos da pilha de E/S do _kernel_ (mudanças de contexto, interrupções, cópias), surgiram várias interfaces.
  - Como ler o diagrama: a linha vermelha é a fronteira entre o espaço de utilizador e o _kernel_. A seta contínua é o pedido e a tracejada a conclusão. O POSIX e o libaio atravessam a fronteira com chamadas ao sistema; o io_uring partilha com o _kernel_ os anéis SQ e CQ; o SPDK nunca a atravessa. As conclusões chegam por interrupção, exceto no SPDK, que faz _polling_.
  - POSIX: síncrona, por `pread` e `pwrite`. Um único pedido em curso de cada vez; portável, mas penaliza cargas intensivas.
  - libaio: assíncrona e só com `O_DIRECT`. Submete pedidos em lote (`io_submit`) e recolhe as conclusões (`io_getevents`), mas continua a atravessar a pilha do _kernel_.
  - io_uring: dois anéis partilhados com o _kernel_, de submissão (SQ) e de conclusão (CQ), sem uma chamada ao sistema por pedido. Com `SQPOLL`, uma _thread_ do _kernel_ consulta a fila.
  - SPDK: contorna o _kernel_ e acede ao controlador NVMe a partir do espaço de utilizador, com _polling_ ativo por _reactors_ fixados em núcleos. A latência mínima custa núcleos de CPU.
  - Cada uma troca simplicidade e portabilidade por desempenho e controlo, e os _benchmarks_ tendem a ser otimizados para uma delas.
  - Transição: o conteúdo e a interface condicionam ambos o desempenho, e é aqui que os _benchmarks_ atuais falham.
]

#slide(title: [Problema], steps: 4)[
  #text(size: 21pt)[O desempenho depende dos dados #sym.arrow.r avaliar exige *cargas realistas*]
  #v(0.15cm)
  #text(size: 17pt, fill: luma(80))[Onde falham os _benchmarks_ mais usados:]
  #v(0.3cm)
  #grid(
    columns: (1fr, 1fr, 1fr),
    column-gutter: 0.45cm,
    numbered([1], [Conteúdo], content-gap(), [duplicados do mesmo bloco, compressão uniforme], [resultados otimistas]),
    uncover("2-", numbered([2], [Interfaces], support-matrix(
      ([FIO], "yyyp"),
      ([Vdbench], "ynnn"),
      ([DEDISbench], "ynnn"),
      widths: (1fr, 1.1fr, 1.45fr),
    ), [nenhum corre a mesma carga nas quatro], [comparações injustas])),
    uncover("3-", numbered([3], [_Traces_], [
      #text(size: 11pt, fill: luma(80))[fração de uma carga da campanha]
      #v(-0.1cm)
      #trace-coverage(([cheetah], 11.5), ([homes], 1.0), ([webmail], 0.3))
    ], [os do FIU (2010) são antigos e curtos], [regime transitório])),
  )
  #v(0.45cm)
  #uncover(4, banner(size: 18pt)[Os valores medidos não refletem o regime de produção])
][
  - Avaliar com rigor exige cargas cujo conteúdo e acessos se aproximem dos de produção. Os _benchmarks_ mais usados (FIO, Vdbench, DEDISbench) falham em três pontos.
  #cue(1)[
    - O FIO obtém duplicados repetindo o mesmo bloco (A, na figura). Em produção, as cópias vêm de muitos blocos e a distâncias variadas.
    - Daí uma localidade artificial: o original está sempre em _cache_ e no índice, e o sistema parece melhor do que é. A compressibilidade é uma taxa global, igual em todos os blocos.
  ]
  #cue(2)[
    O Vdbench e o DEDISbench só usam POSIX síncrono; o FIO cobre libaio e io_uring, mas o SPDK só por um _plugin_ difícil de usar. Sem a mesma carga em todas, não há comparação justa, e o SPDK, essencial com acesso direto ao NVMe, fica por avaliar.
  ]
  #cue(3)[
    Os do FIU (Koller e Rangaswami, 2010) são quase os únicos públicos com assinaturas de conteúdo, e vêm de _hardware_ obsoleto. O maior, o cheetah (86.6 GiB), cobre 11.5% de uma carga da campanha (752.91 GiB); os outros ficam abaixo de 1.1%. O disco nunca chega ao regime estacionário.
  ]
  #cue(4)[Consequência: os valores medidos não correspondem ao regime em que o sistema opera em produção.]
]

#slide(title: [Porque as Soluções Existentes Não Chegam], steps: 2)[
  #set text(size: 14.5pt)
  #align(center, table(
    columns: (8.8cm, 3.6cm, 4.4cm, 3.6cm, 3.6cm),
    inset: (x: 8pt, y: 5pt),
    align: horizon + left,
    table.header(
      [], [*DEDISbench*], [*DEDISbench++*], [*FIO*], [*Vdbench*],
    ),
    table.cell(colspan: 5, fill: luma(235))[*Conteúdo*],
    [Distribuição de duplicados], partial[Absoluta], yes, partial[Taxa global], partial[Rácio global],
    [Compressibilidade por grupo de cópias], no, partial[Múltiplos de 10%], partial[Taxa global], partial[Rácio global],
    table.cell(colspan: 5, fill: luma(235))[*Interfaces de E/S*],
    [libaio e io_uring], no, no, yes, no,
    [SPDK], no, no, partial[_Plugin_], no,
    table.cell(colspan: 5, fill: luma(235))[*_Traces_*],
    [Reprodução de acessos, operações e conteúdo], no, no, partial[Só acessos], no,
    [Combinação com geração sintética], no, no, no, no,
    [Extensão para lá da duração original], no, no, no, no,
  ))
  #v(0.4cm)
  #uncover(2, banner[Cada ferramenta cobre apenas parte do problema])
][
  #cue(1)[
    - *DEDISbench:* distribuição de duplicados em números absolutos (quantos blocos têm X cópias). A carga não pode ser estendida nem encurtada sem violar a distribuição. Ignora a compressão e só usa POSIX síncrono.
    - *DEDISbench++:* acrescenta a compressibilidade por grupo de cópias, mas apenas em múltiplos de 10%, e exige conhecer à partida o número total de blocos.
    - *FIO:* o mais completo nas interfaces. Conteúdo por taxas globais (`dedupe_percentage`, `buffer_compress_percentage`), SPDK através de um _plugin_, e só repete um padrão de acessos já descrito.
    - *Vdbench:* `dedupratio` e `compratio` globais, apenas POSIX síncrono, e corre sobre a JVM.
  ]
  #cue(2)[Nenhuma combina dimensões de um _trace_ com dimensões sintéticas, nem estende um _trace_ para lá da sua duração.]
]

#slide(title: [Objetivos e Contribuições], steps: 3)[
  #block(
    width: 100%,
    inset: (left: 14pt, y: 6pt),
    stroke: (left: 4pt + palette.accent),
    text(size: 20pt)[Avaliar com *realismo* o conteúdo, os acessos e as interfaces de E/S],
  )
  #v(0.35cm)
  #text(size: 17pt, fill: luma(80))[*Prismo*, um _benchmark_ orientado ao bloco, com uma resposta a cada lacuna:]
  #v(0.3cm)
  #grid(
    columns: (1fr, 1fr, 1fr),
    column-gutter: 0.45cm,
    numbered([1], [Conteúdo], content-answer(), [distribuições de duplicados e de compressibilidade], [conteúdo realista], good: true),
    uncover("2-", numbered([2], [Interfaces], box(width: 4.2cm, support-matrix(([Prismo], "yyyy"))), [a mesma carga sobre as quatro interfaces], [comparações justas], good: true)),
    uncover("3-", numbered([3], [_Traces_], [
      #text(size: 11pt, fill: luma(80))[reprodução #box(width: 0.35cm, height: 0.3cm, fill: luma(130)) e extensão #box(width: 0.35cm, height: 0.3cm, fill: palette.callout)]
      #v(-0.1cm)
      #trace-coverage(([cheetah], 11.5), ([homes], 1.0), ([webmail], 0.3), extended: true)
    ], [reproduzidos, combinados e estendidos], [regime estacionário], good: true)),
  )
][
  - Objetivo: tornar as ferramentas de avaliação mais realistas quanto ao conteúdo e aos padrões de acesso, suportando as interfaces de E/S emergentes.
  - O Prismo responde a cada lacuna, com a mesma numeração do slide do problema.
  #cue(1)[Conteúdo: em vez de uma taxa global, distribuições de duplicados em que cada grupo de cópias tem a sua própria compressibilidade.]
  #cue(2)[Interfaces: a geração dos pedidos é separada da submissão, por isso a mesma carga corre sobre POSIX, libaio, io_uring e SPDK.]
  #cue(3)[
    - _Traces_: cada dimensão do pedido pode vir de um _trace_ ou ser sintética, e o _trace_ pode ser prolongado para lá da sua duração.
    - Também: avaliação face ao FIO e ao Vdbench sobre NVMe, Btrfs e ZFS, e duas ferramentas auxiliares. O Astroide converte os _traces_ do FIU para o formato do Prismo. O Deltoide lê os dados escritos no disco e extrai as distribuições, para validar a geração.
  ]
]

// ===========================================================================
// Prismo
// ===========================================================================

#section[Prismo]

#slide(title: [Arquitetura], steps: 5)[
  #align(center, with-step(architecture))
  #v(0.4cm)
  #set text(size: 17pt)
  #align(center, block(
    inset: (x: 14pt, y: 9pt),
    fill: palette.soft,
    radius: 6pt,
    {
      only(1)[Carga descrita num ficheiro: um gerador por dimensão e a interface de E/S]
      only(2)[*Produtor:* constrói o pedido e coloca-o numa fila _lock-free_]
      only(3)[*Consumidor:* submete à interface, sem saber como o pedido foi gerado]
      only(4)[Estruturas reutilizadas: sem alocações no caminho crítico]
      only(5)[*Relatório:* débito · IOPS · latência p50…p99.99 · séries por segundo]
    },
  ))
][
  #cue(1)[
    O utilizador descreve a carga num YAML: para cada dimensão do pedido escolhe um gerador, sintético ou baseado num _trace_, e escolhe a interface de E/S. A partir daí o Prismo instancia os geradores e o motor.
  ]
  #cue(2)[
    - O produtor invoca os geradores, monta o pedido e coloca-o numa fila concorrente _lock-free_ (moodycamel), em lotes de até 64.
    - As filas têm capacidade limitada: se o consumidor não acompanha, o produtor bloqueia e a memória não cresce sem limite.
  ]
  #cue(3)[
    - O consumidor retira os pedidos e submete-os à interface. Não sabe como foram gerados, por isso a mesma carga corre sobre qualquer interface.
    - A geração decorre noutra _thread_, sobreposta à E/S, e não limita a submissão.
    - Cada motor assenta diretamente na biblioteca da interface (libaio, liburing, SPDK), sem camadas intermédias. Nas assíncronas, no fim do _job_ o motor aguarda os pedidos pendentes antes de fechar.
  ]
  #cue(4)[
    - Concluído o pedido, a estrutura volta ao produtor por um segundo canal e é reutilizada. Há um _pool_ de 1024 pacotes pré-alocados, sem alocações no caminho crítico.
    - Cada _job_ é um par produtor-consumidor, com o espaço de endereçamento particionado entre _jobs_.
    - Também: terminação por iterações ou por tempo (o relógio é consultado a cada 4096 iterações) e rampa de aquecimento.
  ]
  #cue(5)[
    - No fim, o relatório: débito, IOPS e percentis de latência (p50 a p99.99, por histograma HDR), por _job_ e para a execução completa, e séries por segundo.
    - Opcionalmente, o registo de cada pedido, em três níveis de detalhe (base, standard, full). Pode ser escrito noutro dispositivo, para não competir com a carga medida.
  ]
]

#slide(title: [Geração dos Pedidos])[
  #let dims = (
    (palette.dup-fill, [_offset_], [Acessos], [onde ler ou escrever], ([Sequencial], [Aleatório], [Zipfian])),
    (rgb("#fbe3c4"), [operação], [Operações], [o que fazer], ([Constante], [Percentagem], [Sequência])),
    (palette.unique-fill, [bloco de dados], [Conteúdo], [com que dados (escritas)], ([Constante], [Aleatório], [Duplicados e compressão])),
  )
  #let chip(body, fill: white, dashed: false) = box(
    width: 100%,
    fill: fill,
    radius: 5pt,
    inset: (y: 7pt),
    stroke: if dashed { 1pt + luma(150) } else { 0.8pt + luma(120) },
    align(center, text(size: 17pt, body)),
  )
  #align(center, text(size: 15pt, fill: luma(70))[Um pedido de E/S tem três dimensões, cada uma com o seu gerador])
  #v(0.25cm)
  #grid(
    columns: (1fr, 1fr, 1fr),
    column-gutter: 0.6cm,
    row-gutter: 0.2cm,
    align: center,
    // o pedido, dividido nas três dimensões
    ..dims.map(((fill, field, _, _, _)) => box(
      width: 100%,
      fill: fill,
      stroke: 0.8pt + luma(110),
      radius: 5pt,
      inset: (y: 9pt),
      text(size: 17pt, weight: "bold", field),
    )),
    ..dims.map(_ => text(size: 22pt, fill: luma(100), sym.arrow.b)),
    ..dims.map(((fill, field, title, question, variants)) => [
      #text(size: 20pt, weight: "bold", title) \
      #text(size: 14pt, fill: luma(80), question)
      #v(0.2cm)
      #stack(
        spacing: 0.22cm,
        ..variants.map(v => chip(v)),
        chip(text(style: "italic")[Trace], fill: fill),
      )
    ]),
  )
  #v(0.15cm)
  #align(center, text(size: 14pt, fill: luma(70))[
    #show raw: set text(size: 13.5pt)
    Operações: barreiras opcionais, por exemplo um `fsync` a cada _N_ escritas
  ])
  #v(0.45cm)
  #banner(size: 18pt)[Dimensões reais e sintéticas combinam-se livremente]
][
  - Cada pedido tem três dimensões independentes: onde (_offset_), o quê (operação) e com que conteúdo. Cada uma tem o seu gerador.
  - Acessos: sequencial (beneficia a localidade espacial), aleatório (nenhuma localidade), Zipfian (localidade temporal, com assimetria configurável).
  - Operações:
    - constante, percentagem (ex. 70/30) ou sequência (ex. `write`, `fsync`);
    - a operação `NOP` mede o débito máximo do próprio _benchmark_;
    - barreiras: injetam, por exemplo, um `fsync` a cada 1024 escritas.
  - Conteúdo: só é gerado nas escritas. O constante e o aleatório servem cenários extremos, e o de duplicados e compressão é o gerador principal.
  - O produtor só conhece a interface abstrata de cada gerador, por isso dimensões reais e sintéticas combinam-se sem tratamento especial.
]

#slide(title: [Conteúdo Descrito por Distribuições])[
  #set text(size: 16pt)
  #let groups = ((50, 1, rgb("#e3f0e2")), (30, 2, rgb("#c4e0c1")), (20, 3, rgb("#a3cd9f")))
  #let reps(r) = if r == 1 [1 repetição] else [#r repetições]
  #let chip(p, r, fill) = box(
    width: 100%,
    fill: fill,
    stroke: 0.8pt + palette.unique-stroke,
    radius: 4pt,
    inset: (x: 10pt, y: 6pt),
    [*#p%* \ #text(size: 13pt, reps(r))],
  )
  #grid(
    columns: (3.6cm, 1fr),
    column-gutter: 0.6cm,
    align: (left + horizon, left + horizon),
    [*Blocos* \ #text(size: 13pt)[por grupo]],
    box(width: 100%, height: 1.15cm, stroke: 0.8pt + palette.unique-stroke, radius: 4pt, clip: true, grid(
      columns: groups.map(((p, r, c)) => p * 1fr),
      rows: 1.15cm,
      ..groups.map(((p, r, c)) => grid.cell(
        fill: c,
        stroke: (right: 0.8pt + palette.unique-stroke),
        align(center + horizon, text(size: 13pt)[*#p%* \ #reps(r)]),
      )),
    )),
  )
  #v(0.5cm)
  #text(size: 15pt, fill: luma(70))[Compressibilidade dentro de cada grupo]
  #v(0.15cm)
  #grid(
    columns: (3.6cm, 1fr),
    column-gutter: 0.6cm,
    row-gutter: 0.35cm,
    align: (left + horizon, left + horizon),
    chip(50, 1, groups.at(0).at(2)), distribution-bar(((40, 10), (60, 50))),
    chip(30, 2, groups.at(1).at(2)), distribution-bar(((20, 20), (80, 10))),
    chip(20, 3, groups.at(2).at(2)), distribution-bar(((40, 30), (60, 0))),
  )
  #v(0.1cm)
  #align(right, text(size: 12pt, fill: luma(80))[em cada segmento: % dos blocos do grupo · redução])
  #v(0.4cm)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 0.5cm,
    callout(width: 100%, size: 15pt)[*Percentagens relativas* · duração ilimitada],
    callout(width: 100%, size: 15pt)[*Qualquer redução* · não só múltiplos de 10%],
  )
][
  - A distribuição tem dois níveis. Primeiro, os blocos repartem-se por grupos de repetições: 50% no grupo de 1 repetição, 30% no de 2, 20% no de 3.
  - Depois, cada grupo tem a sua compressibilidade: no grupo de 1 repetição, 40% dos blocos reduzem 10% e 60% reduzem 50%. O mesmo para os outros grupos.
  - O utilizador descreve isto num ficheiro de configuração, com uma lista de grupos e, em cada um, uma lista de pares percentagem e redução.
  - Cada grupo de repetições tem a sua própria repartição de compressibilidade, o que aproxima o conteúdo da heterogeneidade real.
  - "Percentagens relativas": ao contrário do DEDISbench (valores absolutos), a carga pode durar o tempo que for preciso.
  - "Qualquer redução": ao contrário do DEDISbench++, não está limitada a múltiplos de 10% nem precisa de conhecer o total de blocos.
  - Se perguntarem: `refill_buffers` controla a compressibilidade entre blocos (_buffer_ base partilhado ou não).
  - Se perguntarem como se gera o conteúdo:
    - cada grupo mantém uma janela limitada de blocos com as cópias em falta;
    - em cada escrita sorteia-se o grupo; com a janela cheia, escolhe-se ao acaso um bloco da janela e escreve-se uma cópia, senão entra um bloco novo;
    - depois sorteia-se a redução do grupo: para reduzir X%, fixa-se X% do bloco com um padrão e o resto é aleatório;
    - os números aleatórios são gerados em lote (SHISHUA): 4.8 milhões de blocos por segundo, um custo negligenciável face à E/S.
]

#slide(title: [Cargas Baseadas em _Traces_])[
  #let field(name, width, fill: luma(245), label: none) = stack(
    spacing: 6pt,
    box(width: width, fill: fill, stroke: 0.8pt + luma(110), inset: (y: 8pt), align(center, text(size: 16pt, raw(name)))),
    box(width: width, align(center, text(size: 16pt, weight: "bold", if label == none [#h(1pt)] else { label }))),
  )
  #align(center, stack(
    dir: ltr,
    spacing: 4pt,
    field("timestamp", 4.5cm),
    field("pid", 2.3cm),
    field("process", 3.45cm),
    field("offset", 3.95cm, fill: palette.dup-fill, label: [Acessos]),
    field("size", 2.6cm),
    field("op", 4.05cm, fill: rgb("#fbe3c4"), label: [Operações]),
    field("hash", 4.05cm, fill: palette.unique-fill, label: [Conteúdo]),
  ))
  #align(center, text(size: 12.5pt, fill: luma(80))[Registo de um _trace_ do FIU])
  #v(0.7cm)
  #let fills = (palette.dup-fill, rgb("#fbe3c4"), palette.unique-fill)
  #let real(i, body) = box(
    width: 100%,
    fill: fills.at(i),
    stroke: 0.8pt + luma(110),
    radius: 4pt,
    inset: (y: 8pt),
    align(center, text(size: 15pt)[_trace_ #body]),
  )
  #let synth(body) = box(
    width: 100%,
    stroke: (paint: luma(140), dash: "dashed", thickness: 0.9pt),
    radius: 4pt,
    inset: (y: 8pt),
    align(center, text(size: 15pt, fill: luma(60))[sintético · #body]),
  )
  #grid(
    columns: (5.4cm, 1fr, 1fr, 1fr),
    column-gutter: 0.4cm,
    row-gutter: 0.3cm,
    align: (right + horizon, center + horizon, center + horizon, center + horizon),
    [], [*Acessos*], [*Operações*], [*Conteúdo*],
    text(size: 15pt)[Reprodução integral], real(0)[homes], real(1)[homes], real(2)[homes],
    text(size: 15pt)[Acessos reais], real(0)[homes], synth[70/30], synth[aleatório],
    text(size: 15pt)[Operações reais], synth[Zipf(0.9)], real(1)[cheetah], synth[aleatório],
  )
  #v(0.3cm)
  #banner(size: 16pt)[Isolar o contributo de cada dimensão]
][
  - Cada gerador tem uma implementação `trace`, que lê do registo apenas a dimensão que lhe corresponde: o _offset_ para os acessos, a operação, e a assinatura do conteúdo, que passa a identificador de bloco.
  - _Traces_ do FIU: três servidores em produção (diretórios pessoais, correio, _web_) durante três semanas, com um _hash_ do conteúdo de cada bloco. Quase os únicos públicos que permitem exercitar a deduplicação.
  - O Astroide converte-os para um formato binário. A leitura usa um _buffer_ de tamanho configurável, para _traces_ maiores do que a memória.
  - A grelha mostra três combinações:
    - reprodução integral do servidor de ficheiros homes, com as três dimensões do _trace_;
    - só os acessos reais: a localidade do homes, com operações 70/30 e conteúdo aleatório controlados;
    - só as operações reais: a repartição de operações do cheetah, sobre acessos Zipf(0.9).
  - Na avaliação, estas combinações são as cargas `homes`, `hybaccess` e `hybops`.
  - Cada dimensão escolhe-se no ficheiro de configuração, de forma independente das restantes.
  - Utilidade: perceber se um comportamento vem do padrão de acessos ou do conteúdo, e aproveitar _traces_ incompletos.
]

#slide(title: [Extensão de _Traces_], steps: 4)[
  #align(center, extension-strip())
  #v(0.7cm)
  #let chip(good, body) = box(
    fill: if good { palette.yes } else { palette.no },
    radius: 5pt,
    inset: (x: 9pt, y: 5pt),
    text(size: 15pt)[#text(weight: "bold", fill: if good { rgb("#2e7d32") } else { palette.mark }, if good [+] else [−]) #body],
  )
  #let strategy(title, kind, desc, ..chips) = card(title, height: 8.3cm)[
    #v(0.15cm)
    #align(center, extension-mini(kind))
    #v(0.35cm)
    #text(size: 17pt, desc)
    #v(0.3cm)
    #stack(spacing: 0.25cm, ..chips.pos())
  ]
  #grid(
    columns: (1fr, 1fr, 1fr),
    column-gutter: 0.45cm,
    uncover("2-", strategy(
      [Repetição],
      "repeat",
      [Volta ao início e repete pela mesma ordem],
      chip(true)[preserva tudo],
      chip(false)[carga periódica],
    )),
    uncover("3-", strategy(
      [Amostragem],
      "sample",
      [Sorteia registos de um reservatório (_alias table_)],
      chip(true)[distribuições],
      chip(false)[ordem e correlações],
    )),
    uncover("4-", strategy(
      [Regressão],
      "regression",
      [Ajusta modelos lineares e extrapola],
      chip(true)[correlações (objetivo)],
      chip(true)[memória constante],
    )),
  )
][
  #cue(1)[
    Os _traces_ esgotam-se muito antes de o dispositivo atingir o regime estacionário. Enquanto houver registos, a reprodução é literal; esgotado o ficheiro, a extensão assume a geração e procura semelhança estatística.
  ]
  #cue(2)[Repetição: volta ao início e reproduz pela mesma ordem. Preserva todas as propriedades, mas a carga fica estritamente periódica.]
  #cue(3)[
    - Amostragem por reservatório durante a reprodução: cada registo tem igual probabilidade de ser guardado.
    - Esgotado o ficheiro, constrói-se uma _alias table_ por dimensão, que devolve amostras em $O(1)$ respeitando as frequências observadas.
    - Cada dimensão é amostrada de forma independente: perdem-se a ordem e as correlações entre dimensões.
  ]
  #cue(4)[
    - Regressão: $x$ é o _offset_, $y$ a operação (0 leitura, 1 escrita), $z$ o identificador de bloco, com $y = a_0 + a_1 x + a_2 z$ e $z = b_0 + b_1 x + b_2 y$.
    - Dois modelos lineares ajustados por mínimos quadrados sobre os primeiros registos. O _offset_ é extrapolado com o passo médio, e $y$ e $z$ resolvem-se em conjunto (sistema 2×2), com arredondamento.
    - Memória constante: só guarda os coeficientes.
    - Intenção: capturar correlações. A avaliação mostra que não resulta, porque o bloco vem de um _hash_.
  ]
]

#slide(title: [Prismo Face às Ferramentas Existentes])[
  #set text(size: 14.5pt)
  #let P(body) = table.cell(fill: palette.yes, stroke: (x: 2.2pt + palette.prismo), body)
  #align(center, table(
    columns: (7.2cm, 2.6cm, 3.4cm, 4.6cm, 3.85cm, 3.85cm),
    inset: (x: 8pt, y: 5.5pt),
    align: horizon + left,
    table.header(
      [], table.cell(stroke: (x: 2.2pt + palette.prismo, top: 2.2pt + palette.prismo))[*Prismo*], [*DEDISbench*], [*DEDISbench++*], [*FIO*], [*Vdbench*],
    ),
    table.cell(colspan: 6, fill: luma(235))[*Conteúdo*],
    [Distribuição de duplicados], P[Sim], partial[Absoluta], yes, partial[Taxa global], partial[Rácio global],
    [Compressibilidade por grupo de cópias], P[Sim], no, partial[Múltiplos de 10%], partial[Taxa global], partial[Rácio global],
    table.cell(colspan: 6, fill: luma(235))[*Interfaces de E/S*],
    [libaio e io_uring], P[Sim], no, no, yes, no,
    [SPDK], P[Nativo], no, no, partial[_Plugin_], no,
    table.cell(colspan: 6, fill: luma(235))[*_Traces_*],
    [Reprodução de acessos, operações e conteúdo], P[Sim], no, no, partial[Só acessos], no,
    [Combinação com geração sintética], P[Sim], no, no, no, no,
    [Extensão para lá da duração original], table.cell(fill: palette.yes, stroke: (x: 2.2pt + palette.prismo, bottom: 2.2pt + palette.prismo))[Sim], no, no, no, no,
  ))
][
  - É a mesma tabela do início, agora com a coluna do Prismo: reúne numa só ferramenta o que as outras oferecem de forma parcial e dispersa.
  - Destacar: SPDK nativo, e não por _plugin_; a combinação de _traces_ com geração sintética, que nenhuma outra oferece.
  - Implementação, se perguntarem: C++20 (controlo da memória, sem _garbage collector_); moodycamel::ConcurrentQueue, SHISHUA, Eigen (regressão), HDR histogram, nlohmann/json, spdlog, Boost.Pool; compilado com Meson.
]

// ===========================================================================
// Avaliação
// ===========================================================================

#section[Avaliação]

#slide(title: [Avaliação Experimental])[
  #set text(size: 22pt)
  #set enum(numbering: n => text(fill: palette.accent)[*Q#n*], spacing: 1.1em, body-indent: 0.8em)
  + Os dados e a sua distribuição influenciam o desempenho?
  + Qual o custo das otimizações?
  + Quanto pesa a interface de E/S?
  + Os _traces_ são reproduzidos e estendidos com fidelidade?
  + Em que difere do FIO e do Vdbench?
  #v(0.8cm)
  #takeaway([Antes], [validar o próprio Prismo], size: 20pt)
][
  - Q1: as propriedades dos dados (compressibilidade, duplicados), e a forma como se distribuem, influenciam o desempenho?
  - Q2: o sistema de armazenamento condiciona o benefício, e qual o custo computacional das otimizações?
  - Q3: a interface de E/S influencia o desempenho medido, e como varia com a carga?
  - Q4: as cargas baseadas em _traces_ são fiéis, e as extensões preservam as suas propriedades?
  - Q5: em que difere a avaliação do Prismo da dos _benchmarks_ existentes, e que conclusões isso permite?
  - Pontos de validação: V1, o conteúdo gerado corresponde ao configurado; V2, medições estáveis e comparáveis às do FIO e do Vdbench.
]

#slide(title: [Metodologia])[
  // número grande com a legenda por baixo, para o destaque do topo
  #let tile(n, label, fill: palette.soft) = block(
    width: 100%,
    fill: fill,
    radius: 6pt,
    inset: (y: 10pt),
    align(center)[#text(size: 34pt, weight: "bold", fill: palette.prismo, n) \ #text(size: 16pt, label)],
  )
  #let op(symbol) = text(size: 30pt, fill: luma(120), symbol)
  // valor em destaque com uma legenda discreta
  #let spec(value, caption) = block(below: 0.55cm)[
    #show raw: set text(size: 17pt)
    #text(size: 18pt, weight: "bold", value) \
    #text(size: 14pt, fill: luma(80), caption)
  ]
  #let tag(body, fill) = box(
    fill: fill,
    radius: 4pt,
    inset: (x: 7pt, y: 4pt),
    text(size: 14pt, body),
  )
  #let none-tag = tag(text(fill: luma(130))[—], luma(240))

  #grid(
    columns: (1fr, auto, 1fr, auto, 1fr),
    column-gutter: 0.5cm,
    align: center + horizon,
    tile([15], [cargas base]),
    op[×],
    tile([4], [interfaces de E/S]),
    op[=],
    tile([60], [configurações], fill: palette.callout),
  )
  #v(0.6cm)
  #grid(
    columns: (1fr, 1.25fr, 1fr),
    column-gutter: 0.5cm,
    card([Máquina], height: 7.4cm)[
      #v(0.1cm)
      #spec([2 × Xeon Gold 6342], [48 núcleos, 96 _threads_])
      #spec([188 GiB de RAM], [DDR4-3200])
      #spec([NVMe Dell P5600], [1.46 TiB, Linux 5.4])
    ],
    card([Sistemas], height: 7.4cm)[
      #v(0.15cm)
      #grid(
        columns: (2.3cm, 1fr, 1fr),
        row-gutter: 0.42cm,
        column-gutter: 0.2cm,
        align: (left + horizon, center + horizon, center + horizon),
        [], text(size: 13pt, fill: luma(80))[compressão], text(size: 13pt, fill: luma(80))[deduplicação],
        text(size: 18pt, weight: "bold")[NVMe], none-tag, none-tag,
        text(size: 18pt, weight: "bold")[Btrfs], tag([zstd-3], palette.yes), tag([_offline_], palette.partial),
        text(size: 18pt, weight: "bold")[ZFS], tag([zstd-3], palette.yes), tag([_inline_], palette.dup-fill),
      )
      #v(0.35cm)
      #text(size: 14pt, fill: luma(80))[NVMe em acesso direto, sem sistema de ficheiros]
    ],
    card([Execução], height: 7.4cm)[
      #v(0.1cm)
      #spec([752.91 GiB por carga], [4× a RAM, ou 15 minutos])
      #spec([`O_DIRECT`], [_caches_ limpas e repouso])
      #spec([FIO e Vdbench], [versões 3.42 e 5.04.07])
    ],
  )
][
  - Máquina: 2 × Xeon Gold 6342 (48 núcleos, 96 _threads_), 188 GiB de RAM, NVMe Dell P5600 de 1.46 TiB, Ubuntu 20.04 com Linux 5.4.
  - Sistemas:
    - NVMe sem sistema de ficheiros, para comparar ferramentas e interfaces;
    - Btrfs com zstd-3 e deduplicação _offline_ pelo bees (índice parcial de 1 GiB);
    - ZFS 2.4 com zstd-3, deduplicação _inline_ e `recordsize` de 4 KiB, sem o qual os blocos de 4 KiB duplicados nunca dariam _records_ iguais.
  - 15 cargas base, cada uma a isolar uma dimensão face à anterior, em 4 interfaces: 60 configurações. A lista completa está nos anexos.
  - 752.91 GiB, 4× a memória, porque nos sistemas de ficheiros o `O_DIRECT` não é absoluto com as otimizações ativas. As cargas com barreiras duram 15 minutos.
  - Entre execuções: `sync`, `drop_caches` e 5 minutos de repouso para o dispositivo concluir as tarefas internas.
  - Uma execução por configuração; a dispersão vem das séries por segundo. CPU e memória pelo `pcp dstat`, a única fonte comum às três ferramentas.
]

#slide(title: [Validação: Equivalência em Cargas Genéricas], steps: 4, valign: top)[
  #let top = 128
  #align(center, with-step(s => bars(
    "validation-iops.csv",
    ylabel: [Milhares de IOPS],
    width: 21.5cm,
    height: 9.8cm,
    ylim: (0, top),
    extra: if s == 2 { (mark-group(3, 27), mark-group(4, 27), mark-group(5, 30), mark-group(8, 68)) } else if s == 3 {
      (mark-group(0, 100), mark-group(1, 119), mark-group(2, 34))
    } else if s == 4 { (mark-group(6, 75),) } else { () },
  )))
  #v(0.1cm)
  #align(center, text(size: 15pt)[NVMe, POSIX · dispersão do Prismo: 0.5–2.7%])
  #only(2, note-at(9.6cm, 2.2cm, size: 16pt)[Aleatórias: as três medem o mesmo])
  #only(3, note-at(9.6cm, 2.2cm, size: 16pt)[Sequenciais: Prismo até 5% acima])
  #only(4, note-at(13.4cm, 2.9cm, size: 16pt)[`seqwrite90`: 20% abaixo do FIO])
][
  #cue(1)[
    - Nove cargas genéricas, NVMe sem sistema de ficheiros, interface POSIX: o único cenário em que as três ferramentas são diretamente comparáveis.
    - O coeficiente de variação do Prismo fica entre 0.50% e 2.71%, por isso diferenças abaixo de 3% contam como equivalência. O Vdbench passa os 9% em várias cargas (pausas da JVM).
  ]
  #cue(2)[Nas cargas aleatórias o dispositivo satura muito antes de qualquer ferramenta chegar ao seu limite, e as três medem a mesma realidade.]
  #cue(3)[Nas sequenciais o Prismo fica até cerca de 5% acima, graças ao produtor-consumidor: o pedido seguinte é preparado enquanto o anterior aguarda o dispositivo.]
  #cue(4)[
    - `seqwrite90`: cerca de 20% abaixo do FIO, com exatamente o mesmo trabalho (operações, volume, repartição), só com mais duração.
    - Não é a geração de conteúdo: no FIO, `buffer_compress_percentage` também ativa o `refill_buffers`, e os geradores têm duas ordens de grandeza de folga.
    - Na `seqwrite64`, com 16× menos pedidos, o Prismo volta a ganhar. Aponta para um custo por pedido, e não por byte.
  ]
  - Se perguntarem: a sequencial faz 8.6× a aleatória; a Zipfian fica 14% abaixo da uniforme, tanto no Prismo como no FIO, logo é efeito do dispositivo (o _garbage collector_ esgota os blocos livres da zona quente).
]

#slide(title: [Validação: o Prismo Não Limita a Avaliação])[
  #grid(
    columns: (auto, 1fr),
    column-gutter: 1.2cm,
    grid(
      columns: 2,
      column-gutter: 0.6cm,
      row-gutter: 0.5cm,
      component-bars("Acesso", title: [Gerador de acessos], width: 6.2cm, height: 3.3cm),
      component-bars("Conteúdo", title: [Gerador de conteúdo], width: 6.2cm, height: 3.3cm),
      component-bars("Operação", title: [Gerador de operações], width: 6.2cm, height: 3.3cm),
      component-bars("Extensão", title: [Extensão de _trace_], width: 6.2cm, height: 3.3cm),
    ),
    align(horizon)[
      #text(size: 13pt, fill: luma(70))[milhões de operações por segundo]
      #v(0.5cm)
      #text(size: 17pt)[Pior caso]
      #v(-0.2cm)
      #text(size: 28pt, weight: "bold", fill: palette.prismo)[1.6 M ops/s]
      #v(0.3cm)
      #text(size: 17pt)[Margem face ao máximo medido]
      #v(-0.2cm)
      #text(size: 28pt, weight: "bold", fill: palette.prismo)[≈ 14×]
    ],
  )
  #v(0.5cm)
  #takeaway([V2], [mede-se o sistema de armazenamento, e não o _benchmark_], size: 17pt)
][
  - Cada gerador foi exercitado isoladamente, sem E/S, durante 100 milhões de invocações.
  - Duas ordens de grandeza entre variantes: do gerador de operações constante (845 M/s) ao de duplicados (4.8 M blocos/s).
  - Os geradores atuam em série, por isso somam-se os tempos:
    - pior combinação convencional (Zipfian, percentagem e duplicados): 294 ns, 3.4 M ops/s;
    - três extensões por regressão: 1.6 M ops/s, cerca de 14× os 113 k IOPS da `seqread`, o máximo observado.
  - Na execução real, o tempo de CPU em modo utilizador (onde vive a geração) nunca passa de 0.77% e fica sempre abaixo do de sistema. A espera por E/S domina (gráfico nos anexos).
  - Conclusão (V2): as medições são estáveis e comparáveis, e medem o sistema de armazenamento.
]

#slide(title: [Validação da Geração de Conteúdo])[
  #grid(
    columns: (auto, 1fr),
    column-gutter: 1cm,
    align: horizon,
    bars(
      "content-dedup.csv",
      ylabel: [Blocos escritos (%)],
      xlabel: [Cópias adicionais por bloco],
      width: 9.4cm,
      height: 7cm,
      ylim: (0, 60),
    ),
    [
      #set text(size: 15pt)
      #table(
        columns: (2.4cm, 1fr, 1fr),
        inset: (x: 6pt, y: 7pt),
        align: horizon + left,
        table.header([*Cópias*], [*Configurado*], [*Medido*]),
        [0], [50% sem redução \ 50% com −50%], [49.7% sem redução \ 50.3% com −49.7%],
        [1], [70% com −30% \ 30% com −20%], [71.2% com −30.2% \ 28.8% com −19.8%],
        [3], [100% sem redução], [100% sem redução],
      )
    ],
  )
  #v(0.4cm)
  #takeaway([V1], [desvios ≤ 1.2% face ao configurado], size: 17pt)
][
  - A equivalência anterior valida a instrumentação. Falta validar o que distingue o Prismo: o conteúdo.
  - Carga `dedup`: três grupos de duplicados, cada um com a sua compressibilidade. O Deltoide lê os dados escritos no disco e extrai as distribuições (compressibilidade medida com zstd).
  - Desvios até 1.1% na repartição de duplicados e até 1.2% na compressibilidade.
  - Curiosidade do algoritmo: a percentagem medida no último nível de cópias nunca excede a configurada, porque é o último estágio da janela.
  - O FIO e o Vdbench não conseguem exprimir esta configuração: só admitem uma taxa única.
]

#slide(title: [Impacto da Compressibilidade], steps: 4, valign: top)[
  #grid(
    columns: (auto, auto, 1fr),
    column-gutter: 0.4cm,
    with-step(s => bars(
      "impact-compression.csv",
      only-rows: ("btrfs",),
      ylabel: [Milhares de IOPS],
      width: 5.4cm,
      height: 9.8cm,
      ylim: (0, 27),
      legend: false,
      extra: if s == 4 { (mark(-0.44, 0.145, 0, 21.6),) } else { () },
    )),
    with-step(s => bars(
      "impact-compression.csv",
      only-rows: ("zfs",),
      width: 5.4cm,
      height: 9.8cm,
      ylim: (0, 6.75),
      legend: false,
      extra: if s >= 2 and s <= 3 { (mark(-0.44, 0.145, 0, 5.0),) } else { () },
    )),
    [
      #tools-legend()
      #v(0.4cm)
      #uncover("3-")[
        #set text(size: 15pt)
        *Média igual: 30%*
        #v(0.15cm)
        #text(size: 13pt)[FIO]
        #distribution-bar(((100, 30),), height: 1cm, size: 11pt)
        #v(0.15cm)
        #text(size: 13pt)[Prismo]
        #distribution-bar(((50, 0), (30, 50), (20, 75)), height: 1cm, size: 11pt)
      ]
    ],
  )
  #only(2, note-at(14cm, 2.6cm, size: 17pt)[ZFS: divergem *31%*])
  #only("3-", place(bottom + center, banner(size: 17pt)[Q1 · Conta a forma da distribuição, não só a média]))
  #only(4, note-at(14cm, 7.1cm, size: 16pt)[Btrfs: −16%, dentro da dispersão])
][
  #cue(1)[
    Carga `compress`, acessos Zipf(0.9), sobre Btrfs e ZFS. O Prismo e o FIO executam exatamente a mesma carga; só o conteúdo difere.
  ]
  #cue(2)[
    No ZFS o débito diverge cerca de 31% entre o Prismo e o FIO, aproximadamente o dobro da dispersão (10–18% nos sistemas de ficheiros). É a única divergência de débito desta secção que excede a dispersão.
  ]
  #cue(3)[
    - E a compressibilidade média é a mesma, 30%: o Prismo tem metade dos blocos incompressíveis, 30% a reduzir metade e 20% a reduzir três quartos; o FIO aplica 30% a todos.
    - O sistema responde à forma da distribuição, que uma taxa única não consegue exprimir: em produção há blocos incompressíveis (multimédia, dados cifrados) e outros muito redundantes, com a mesma média.
  ]
  #cue(4)[
    - No Btrfs divergem 16% no sentido oposto, mas a dispersão ronda os 13% e os intervalos sobrepõem-se: não é uma diferença efetiva.
    - A dispersão vem da arquitetura do Btrfs: comprime _extents_ maiores do que o bloco de 4 KiB, que juntam blocos de compressibilidade diferente.
    - Para decidir, seria preciso medir o espaço ocupado em disco (trabalho futuro).
  ]
  - Se perguntarem: face à linha de base `zipfrw`, a `compress` ganha 26% (Btrfs) e 32% (ZFS), mas tem mais escritas, que retornam pela _cache_. O ganho não é todo da compressibilidade.
]

#slide(title: [Deduplicação e Custo das Otimizações], steps: 3, valign: top)[
  #align(center, grid(
    columns: 3,
    column-gutter: 0.8cm,
    align: bottom,
    bars(
      "impact-dedup-zfs.csv",
      ylabel: [Milhares de IOPS (ZFS)],
      width: 7.6cm,
      height: 8.4cm,
      ylim: (0, 7.2),
    ),
    uncover("2-", with-step(s => bars(
      "impact-cpu.csv",
      ylabel: [Utilização de CPU (%)],
      width: 5.6cm,
      height: 8.4cm,
      ylim: (0, 15.5),
      legend: false,
      extra: if s == 2 { (mark-group(1, 14.8),) } else if s == 3 { (mark(-0.44, 0.145, 0, 4.5),) } else { () },
    ))),
    uncover("2-", with-step(s => bars(
      "impact-ram.csv",
      ylabel: [Memória (GiB)],
      width: 5.6cm,
      height: 8.4cm,
      ylim: (0, 100),
      legend: false,
      extra: if s == 2 { (mark-group(1, 96),) } else { () },
    ))),
  ))
  #only(1, note-at(10.5cm, 2.0cm, size: 17pt)[`compress` ≈ `dedup` \ duplicados sem efeito no débito])
  #only(2, place(bottom + center, banner(size: 17pt)[Q2 · ZFS: ≈5× a CPU do Btrfs e ≈60 GiB de memória]))
  #only(3, place(bottom + center, banner(size: 17pt)[Btrfs: o FIO gasta 2× a CPU do Prismo]))
][
  #cue(1)[
    - Só o ZFS: no Btrfs a deduplicação é _offline_ e nada garante que o bees passe pelos dados dentro da janela de medição.
    - A `dedup` reproduz quase exatamente a `compress`: diferenças abaixo de 2%, muito menores do que a dispersão.
    - Duas explicações possíveis:
      - a carga `dedup` é menos compressível (22% contra 30%), o que pode anular o ganho dos duplicados;
      - a execução é limitada pelo anfitrião (CPU e memória) e não pelo disco, logo evitar escritas não aumenta o débito.
  ]
  #cue(2)[
    O ZFS consome cerca de 5× a CPU do Btrfs e perto de 60 GiB de memória (contra ~10 GiB), porque otimiza no caminho crítico e pelo dimensionamento do ARC. Reforça a segunda explicação.
  ]
  #cue(3)[
    - No Btrfs, o FIO gasta praticamente o dobro da CPU do Prismo, uma diferença que excede a dispersão, para um débito indistinguível.
    - Metade dos blocos do Prismo são incompressíveis e o zstd descarta-os cedo; os do FIO, todos a 30%, obrigam ao trabalho completo.
    - Também o custo de comprimir depende da forma da distribuição.
  ]
  - Se perguntarem pela memória no ZFS: o Prismo ocupa ~8 GiB menos do que o FIO, mas a série oscila mais de 20 GiB com o crescimento do ARC. Tratam-se como equivalentes.
]

#slide(title: [Interfaces de E/S: Débito], steps: 4, valign: top)[
  #grid(
    columns: (auto, 1fr, 1fr, 1fr),
    column-gutter: 0.3cm,
    row-gutter: 0.15cm,
    align: center + horizon,
    [],
    [*`seqread`* #text(size: 13pt)[sequencial]],
    [*`seqwrite64`* #text(size: 13pt)[blocos de 64 KiB]],
    [*`randread`* #text(size: 13pt)[aleatória]],
    shared-ylabel[Milhares de IOPS],
    with-step(s => bars("interfaces-wl02.csv", width: 6.9cm, height: 8.5cm, ylim: (0, 520), legend: false, tick-size: 10.5pt,
      extra: if s == 1 { (mark-group(0, 135), mark(0.5, 3.5, 0, 490)) } else { () })),
    with-step(s => bars("interfaces-wl03.csv", width: 6.9cm, height: 8.5cm, ylim: (0, 36), legend: false, tick-size: 10.5pt,
      extra: if s == 2 { (mark(-0.45, 3.45, 0, 32.5),) } else { () })),
    with-step(s => bars("interfaces-wl04.csv", width: 6.9cm, height: 8.5cm, ylim: (0, 470), legend: false, tick-size: 10.5pt,
      extra: if s == 3 { (mark-group(0, 30), mark-bar(3, 0, 3, 275)) } else if s == 4 { (mark(0.5, 3.5, 0, 425),) } else { () })),
  )
  #v(0.1cm)
  #align(center, tools-legend[NVMe em acesso direto])
  #only(1, place(bottom + center, banner(size: 17pt)[Sequencial: assíncronas ≈4× o POSIX]))
  #only(2, place(bottom + center, banner(size: 17pt)[64 KiB: todas saturam o disco (1.8 GiB/s)]))
  #only(3, place(bottom + center, banner(size: 17pt)[Aleatória: até 19× o POSIX]))
  #only(4, place(bottom + center, banner(size: 17pt)[Assíncronas: o FIO chega ao dobro do Prismo]))
][
  - Mesma carga e parametrização em todas as interfaces: libaio e io_uring com fila de 128, io_uring com `SQPOLL`, SPDK com 4 _reactors_ e 8 _threads_ lógicas.
  #cue(1)[
    - Sequencial: as assíncronas chegam a 4× o POSIX na leitura (4.8× na escrita). O POSIX bloqueia em cada operação; as outras mantêm dezenas de pedidos em curso.
    - O Prismo iguala ou supera o FIO, cerca de 20% acima no libaio.
    - O SPDK fica 10–14% abaixo do io_uring e do libaio, também no FIO. Provável causa no Prismo: a configuração de _reactors_ não favorece um único produtor sequencial. Não está totalmente explicado.
  ]
  #cue(2)[Com blocos de 64 KiB, todas ficam em ~28 k IOPS, cerca de 1.8 GiB/s: o limite passa a ser a largura de banda do disco. A interface só conta enquanto o limite é o número de pedidos.]
  #cue(3)[Leitura aleatória: 14× com io_uring e libaio, 19× com SPDK. A latência de cada acesso fica sobreposta entre pedidos concorrentes, em vez de exposta à aplicação.]
  #cue(4)[
    - O FIO chega a cerca do dobro do Prismo na `randread` (60% acima na `randrw`): a maior discrepância do capítulo.
    - A latência do Prismo duplica nas assíncronas; em POSIX coincide ao décimo de microssegundo. Com a mesma profundidade de fila, o dobro da latência dá metade do débito.
    - É igual no io_uring e no libaio, logo o estrangulamento é anterior à interface. Excluídos os geradores e o canal (10.2 M ops/s).
    - Hipótese, por confirmar: o ciclo do consumidor, que submete e recolhe na mesma _thread_. Ver o anexo.
  ]
]

#slide(title: [Interfaces de E/S: Concorrência], steps: 4, valign: top)[
  #grid(
    columns: (auto, 1fr, 1fr),
    column-gutter: 0.6cm,
    row-gutter: 0.15cm,
    align: center + horizon,
    [],
    [*`randrw`* #text(size: 13pt)[1 _job_]],
    [*`randrw3j`* #text(size: 13pt)[3 _jobs_]],
    shared-ylabel[Milhares de IOPS],
    with-step(s => bars("interfaces-wl05.csv", width: 10.8cm, height: 8.5cm, tick-size: 11pt, ylim: (0, 400), legend: false,
      extra: if s == 1 { (mark-bar(2, 0, 3, 240),) } else if s == 2 { (mark-bar(1, 0, 3, 240),) } else if s == 3 { (mark-bar(3, 0, 3, 262),) } else { () })),
    with-step(s => bars("interfaces-wl09.csv", width: 10.8cm, height: 8.5cm, tick-size: 11pt, ylim: (0, 400), legend: false,
      extra: if s == 1 { (mark-group(2, 385),) } else if s == 2 { (mark-group(1, 370),) } else if s == 3 { (mark-bar(3, 0, 3, 115),) } else { () })),
  )
  #v(0.1cm)
  #align(center, tools-legend())
  #only(1, place(bottom + center, banner(size: 17pt)[libaio escala: 215 k #sym.arrow.r 326 k IOPS]))
  #only(2, place(bottom + center, banner(size: 17pt)[io_uring estagna]))
  #only(3, place(bottom + center, banner(size: 17pt)[SPDK cai: 238 k #sym.arrow.r 87 k IOPS]))
  #only(4, place(bottom + center, banner(size: 17pt)[Q3 · Nenhuma interface vence sempre]))
][
  - A mesma carga aleatória 50/50, com 1 e com 3 _jobs_ (cada um com fila e _thread_ próprias).
  #cue(1)[libaio: de 215 k para 326 k IOPS, igual ao FIO. O único cenário assíncrono em que as duas ferramentas convergem. A CPU sobe apenas 12% para mais 52% de débito.]
  #cue(2)[
    - io_uring não escala em nenhuma das ferramentas. No Prismo a CPU sobe mais de metade sem ganho.
    - Causa: as _threads_ de `SQPOLL` do _kernel_ fazem espera ativa e a configuração fixa-as todas no mesmo núcleo, nas duas ferramentas.
  ]
  #cue(3)[
    - SPDK: de 238 k para 87 k IOPS no Prismo, a maior degradação do capítulo.
    - A máscara de _reactors_ é definida por interface e não por _job_, por isso os 3 _jobs_ disputam os mesmos 4 núcleos.
    - O FIO escapa porque o _plugin_ `spdk_bdev` faz _polling_ dentro da _thread_ de cada _job_ (a CPU sobe de 4.3% para 9.1%, sem perder débito).
  ]
  #cue(4)[
    - A interface condiciona fortemente o débito, de nulo a 19×, mas nenhuma vence em todos os cenários.
    - O desempenho depende da configuração face ao _hardware_ e ao paralelismo, algo que só se vê quando o _benchmark_ expõe estes parâmetros (V3).
  ]
]

#slide(title: [Reprodução e Extensão de _Traces_], steps: 4)[
  #v(0.2cm)
  #with-step(s => trace-lines(
    "traces-signatures.csv",
    ylabel: [Duplicados na janela (%)],
    width: 15.5cm,
    height: 9.6cm,
    ylim: (-2, 50),
    strategies: ("repeat", "sample", "regression").slice(0, s - 1),
  ))
  #only(1, note-at(17.9cm, 3.6cm, size: 16pt)[*Reprodução* fiel \ 21% a 46% de duplicados])
  #only(2, note-at(17.9cm, 3.6cm, size: 16pt)[*Repetição* \ repete a curva])
  #only(3, note-at(17.9cm, 3.6cm, size: 16pt)[*Amostragem* \ 9.9% na janela \ 54.7% no total])
  #only(4, note-at(17.9cm, 3.6cm, size: 16pt)[*Regressão* \ nenhum duplicado])
][
  - _Trace_ homes: 100 mil registos reproduzidos e depois 100 mil gerados por cada estratégia. A linha tracejada marca o fim do ficheiro.
  - Percentagem de blocos repetidos numa janela de 2000 pedidos.
  #cue(1)[
    - Durante a reprodução os duplicados variam entre 21% e 46%, com média de 36.5%. Alternam períodos de muito conteúdo repetido com outros quase sem repetições.
    - Uma taxa global de 36.5% descreve a média, mas não a alternância, e é a alternância que decide se um índice parcial ainda tem o original quando chega a cópia.
  ]
  #cue(2)[A repetição reproduz exatamente a curva (no total, o segundo ciclo é todo duplicado, porque esse conteúdo já está em disco).]
  #cue(3)[
    - A amostragem desce para 9.9% na janela, mas sobe para 54.7% no total, acima dos 36.5% do _trace_.
    - O reservatório tem cerca de 63 mil identificadores distintos, de onde se sorteiam 100 mil de forma independente: os mais frequentes repetem-se muitas vezes, mas raramente perto uns dos outros.
    - Preserva a quantidade de duplicados e destrói a sua concentração no tempo.
  ]
  #cue(4)[
    - A regressão anula os duplicados. O porquê está no slide seguinte.
    - Um sistema avaliado assim paga o custo da tabela de deduplicação sem nunca eliminar nada: é o seu pior caso.
  ]
]

#slide(title: [Porque Falha a Extensão por Regressão], steps: 4)[
  #let stage(n, title, visual, formula, caption) = card([#text(fill: palette.accent)[#n] #h(0.2em) #title], height: 8.3cm)[
    #v(0.1cm)
    #align(center, visual)
    #v(0.25cm)
    #align(center, text(size: 16pt, formula))
    #v(0.2cm)
    #text(size: 15pt, fill: luma(60), caption)
  ]
  #let next = align(horizon, text(size: 26pt, fill: luma(120), sym.arrow.r))
  #grid(
    columns: (1fr, auto, 1fr, auto, 1fr),
    column-gutter: 0.2cm,
    stage([1], [_Offset_ extrapolado], why-offset(), $x_(n+k) = x_n + k Delta$, [desce sempre: um varrimento sequencial]),
    uncover("2-", next),
    uncover("2-", stage([2], [Bloco previsto], why-hash(), $z = b_0 + b_1 x + b_2 y$, [o bloco vem de um _hash_, sem relação linear com o _offset_])),
    uncover("3-", next),
    uncover("3-", stage([3], [Sequência monótona], why-sequence(), $z approx b'_0 + b_1 x$, [com $x$ monótono, nenhum identificador se repete: 0% de duplicados])),
  )
  #v(0.5cm)
  #uncover(4, takeaway([Pior caso], [o sistema paga a tabela de deduplicação sem nunca eliminar uma escrita], size: 17pt))
][
  - Explica a curva vermelha do slide anterior: os duplicados caem para zero logo após o fim do ficheiro.
  #cue(1)[
    - O _offset_ $x$ é a única dimensão prolongada sem o modelo: extrapola-se do último valor com o passo médio $Delta$.
    - No homes $Delta$ é negativo (parte dos 357 GiB e recua 775.8 KiB por pedido): um varrimento sequencial inverso.
  ]
  #cue(2)[
    - O bloco $z$ e a operação $y$ vêm de dois modelos lineares, ajustados por mínimos quadrados.
    - Mas o bloco é o _hash_ do conteúdo: uma nuvem sem relação linear com o _offset_, e o ajuste colapsa numa proporcionalidade a $x$.
    - A operação prevista fica entre 0.95 e 1.20 e arredonda sempre para escrita, logo $y$ é constante.
  ]
  #cue(3)[Com $x$ monótono e $y$ constante, $z$ é monótono: no _trace_ os blocos repetem-se (17, 4), na regressão nunca. Daí 0% de duplicados.]
  #cue(4)[
    - O sistema mantém a tabela de deduplicação sem nunca eliminar nada: é medido no pior caso.
    - A estratégia mais sofisticada acaba por ser a menos fiel.
    - Se perguntarem como corrigir: trabalho futuro, por exemplo modelar a distância entre reutilizações de um bloco em vez do identificador.
  ]
]

#slide(title: [Extensão de _Traces_: Síntese])[
  #set text(size: 18pt)
  #let g(body) = table.cell(fill: palette.yes, body)
  #let w(body) = table.cell(fill: palette.partial, body)
  #let r(body) = table.cell(fill: palette.no, body)
  #align(center, block(radius: 8pt, clip: true, table(
    columns: (5cm, 1fr, 1fr, 1fr),
    inset: (x: 12pt, y: 14pt),
    // separadores brancos em vez de linhas, e cabeçalhos num tom claro
    stroke: 2.5pt + white,
    align: horizon + left,
    fill: (x, y) => if x == 0 and y == 0 { white } else if x == 0 or y == 0 { palette.soft },
    table.header([], [*Acessos*], [*Operações*], [*Duplicados*]),
    [*Repetição*], g[Preservados], g[Preservadas], g[Preservados],
    [*Amostragem*], w[Sem ordem], w[Achatadas na média], w[Sem concentração temporal],
    [*Regressão*], r[Varrimento sequencial], r[Só escritas], r[Nenhum],
  )))
  #v(0.6cm)
  #takeaway([Q4], [reprodução fiel, mas cada extensão sacrifica uma propriedade], size: 17pt)
][
  - Acessos: a repetição preserva a localidade; a amostragem conserva os endereços mas não a ordem; a regressão troca o padrão irregular por um varrimento sequencial inverso (parte dos 357 GiB e recua 775.8 KiB por pedido). Gráfico nos anexos.
  - Operações: a repetição mantém a oscilação (76–100% de escritas); a amostragem achata-a nos 91.5% da média; a regressão prevê sempre escrita (o valor fica entre 0.95 e 1.20 e arredonda para 1), logo só escritas.
  - Escolha da estratégia: repetição para preservar a localidade e o conteúdo; amostragem para variabilidade sem compromisso com a ordem.
  - Transição: até aqui o _trace_ foi uma carga a reproduzir e a prolongar. Falta o caso em que só se aproveita parte dele.
]

#slide(title: [Combinação com Geração Sintética])[
  #let fills = (palette.dup-fill, rgb("#fbe3c4"), palette.unique-fill)
  #let dim(i, real) = box(
    width: 100%,
    height: 0.75cm,
    radius: 4pt,
    fill: if real { fills.at(i) } else { white },
    stroke: if real { 0.8pt + luma(110) } else { (paint: luma(140), dash: "dashed", thickness: 0.9pt) },
    align(center + horizon, text(size: 12.5pt, fill: if real { black } else { luma(60) }, if real [_trace_] else [sintético])),
  )
  // débito e desvio padrão de cada carga, lidos do mesmo CSV da dissertação
  #let rows = csv("../report/data/traces-iops.csv").slice(1).map(r => (float(r.at(1)), float(r.at(2))))
  #let composition = ((true, false, false), (false, true, false), (true, true, true), (true, true, true))
  #let names = ("hybaccess", "hybops", "homes", "webmail")
  #let scale = 5.0
  #let reference = 3.953
  #let row-height = 1.15cm
  #let bar-cell(value, std) = box(width: 100%, height: row-height, {
    place(left + horizon, rect(width: value / scale * 100%, height: 0.62cm, fill: palette.prismo, radius: (right: 3pt)))
    // desvio padrão da série por segundo
    place(left + horizon, dx: (value - std) / scale * 100%, line(length: 2 * std / scale * 100%, stroke: 1.2pt + black))
    place(left + horizon, dx: (value - std) / scale * 100%, line(angle: 90deg, length: 0.3cm, start: (0pt, -0.15cm), stroke: 1.2pt + black))
    place(left + horizon, dx: (value + std) / scale * 100%, line(angle: 90deg, length: 0.3cm, start: (0pt, -0.15cm), stroke: 1.2pt + black))
    // linha de referência da randrw no ZFS, contínua de linha para linha
    place(left + top, dx: reference / scale * 100%, line(angle: 90deg, length: row-height, stroke: (paint: luma(60), dash: "dashed", thickness: 1pt)))
    place(left + horizon, dx: (value + std) / scale * 100% + 0.2cm, text(size: 13pt)[#calc.round(value, digits: 2) k])
  })
  #grid(
    columns: (3cm, 2.3cm, 2.3cm, 2.3cm, 1fr),
    column-gutter: 0.25cm,
    row-gutter: 0pt,
    align: (left + horizon, center + horizon, center + horizon, center + horizon, left + horizon),
    [], text(size: 13pt, weight: "bold")[Acessos], text(size: 13pt, weight: "bold")[Operações], text(size: 13pt, weight: "bold")[Conteúdo],
    box(width: 100%, height: 0.8cm, place(left + bottom, dx: reference / scale * 100% - 0.75cm, dy: -0.1cm, {
      show raw: set text(size: 13pt)
      text(fill: luma(50))[`randrw`]
    })),
    ..range(4).map(i => (
      box(height: row-height, align(horizon, text(size: 16pt, {
        show raw: set text(size: 15pt)
        raw(names.at(i))
      }))),
      ..composition.at(i).enumerate().map(((j, real)) => dim(j, real)),
      bar-cell(..rows.at(i)),
    )).flatten(),
    [], [], [], [],
    box(width: 100%, height: 0.7cm, {
      place(left + top, line(length: 100%, stroke: 0.8pt + luma(120)))
      for t in range(6) {
        place(left + top, dx: t / scale * 100%, line(angle: 90deg, length: 0.15cm, stroke: 0.8pt + luma(120)))
        place(left + top, dx: t / scale * 100% - 0.1cm, dy: 0.2cm, text(size: 11pt, fill: luma(60), str(t)))
      }
    }),
    [], [], [], [], align(center, text(size: 13pt, fill: luma(60))[milhares de IOPS no ZFS]),
  )
  #v(0.5cm)
  #takeaway([Equivalentes], [o valor das híbridas está em isolar cada dimensão, e não no débito], size: 17pt)
][
  - ZFS com POSIX. Só o Prismo, porque nenhuma das outras ferramentas replica _traces_ desta natureza.
  - `hybaccess` e `hybops` usam uma só dimensão real; `homes` e `webmail` reproduzem o _trace_ inteiro e prolongam-no com as estratégias de extensão.
  - As quatro ficam entre 3485 e 4169 IOPS. A maior diferença é inferior ao desvio padrão da `hybaccess`: são equivalentes.
  - As híbridas ficam uma abaixo e outra acima das integrais, logo não há um efeito sistemático de trocar dimensões reais por sintéticas.
  - A `hybaccess` é a mais dispersa e a única dominada por leituras, como a `randread`, a mais lenta da linha de base do ZFS: pesa a proporção de leituras, e não a origem dos acessos.
  - A linha tracejada é a `randrw` da linha de base, que cai dentro da dispersão das quatro.
  - As integrais escrevem conteúdo duplicado real e as híbridas blocos aleatórios, sem vantagem para as primeiras. É coerente com a deduplicação sem efeito no ZFS.
  - Limitação: separar o efeito da estrutura temporal exigiria medir o espaço em disco e a taxa de acerto da tabela de deduplicação.
]

// ===========================================================================
// Conclusão
// ===========================================================================

#section[Conclusão]

#slide(title: [Síntese dos Resultados])[
  #let effect(value, title, detail, width) = (
    align(right + horizon, text(size: 28pt, weight: "bold", fill: palette.prismo, value)),
    align(horizon)[*#title* \ #text(size: 14pt, fill: luma(70), detail)],
    align(left + horizon, box(width: width, height: 0.6cm, fill: palette.prismo)),
  )
  #grid(
    columns: (3.6cm, 10.4cm, 1fr),
    column-gutter: 0.5cm,
    row-gutter: 0.55cm,
    ..effect([19×], [Interface de E/S], [leitura aleatória], 100%),
    ..effect([8.6×], [Ordem dos acessos], [sequencial vs. aleatória], 45%),
    ..effect([31%], [Distribuição do conteúdo], [ZFS, mesma média], 7%),
    ..effect([14%], [Concentração dos acessos], [Zipf vs. uniforme], 6%),
  )
  #v(0.7cm)
  #takeaway([Q5], [igual nas cargas genéricas, diferente onde o conteúdo e os _traces_ contam], size: 16pt)
][
  - Hierarquia do que mais pesa no desempenho medido, que nenhuma secção isolada estabelece:
    - a interface de E/S: até 19× no Prismo (30× no FIO) na leitura aleatória;
    - a ordem dos acessos: 8.6× entre sequencial e aleatória;
    - a concentração dos acessos: 14% entre Zipf e uniforme;
    - a distribuição do conteúdo: 31% no ZFS.
  - Cautela: apenas o efeito do conteúdo foi medido sobre sistemas de ficheiros; os restantes sobre o dispositivo em acesso direto.
  - O resultado mais consequente não é o ganho em si, mas a dependência da forma da distribuição.
  - Q5 e V4: o Prismo coincide com os _benchmarks_ existentes nas cargas genéricas e afasta-se precisamente onde o conteúdo e os _traces_ intervêm. A divergência de 31% vem do conteúdo, e não da instrumentação, cuja equivalência foi demonstrada.
]

#slide(title: [Conclusão])[
  #set text(size: 20pt)
  #set list(spacing: 1em)
  #align(center, box(align(left)[
    - *Prismo*: geração separada da submissão, conteúdo por distribuições
    - *Validado*: equivalente ao FIO e ao Vdbench, desvios ≤ 1.2%
    - *Resultados*:
      - mesma média, ZFS diverge *31%*
      - interface: até *19×*
      - _traces_ reproduzidos, estendidos e decompostos
  ]))
  #v(1cm)
  #banner(size: 19pt)[Fidelidade do conteúdo e dos acessos #sym.arrow.r avaliação representativa]
][
  - Os _benchmarks_ mais usados descrevem o conteúdo por taxas únicas e reproduzem mal as cargas reais, por isso medem um regime diferente do de produção.
  - O Prismo gera conteúdo com distribuições de duplicados e compressibilidade, corre a mesma carga em quatro interfaces, e reproduz, estende e decompõe _traces_.
  - Validação: medições estáveis e equivalentes às ferramentas de referência; a combinação de geradores mais exigente sustenta 14× o débito máximo observado; distribuições reproduzidas com desvios até 1.2%.
  - Resultados: com a mesma compressibilidade média, 31% de diferença no ZFS; até 19× entre interfaces, com a configuração face ao _hardware_ a ser determinante; _traces_ fiéis, com cada extensão a ter o seu compromisso.
  - Mensagem final: avaliar com rigor exige cargas fiéis ao conteúdo e aos pedidos de produção, e é esse o contributo do Prismo.
]

#slide(title: [Trabalho Futuro])[
  #let tile(area, title, body) = block(
    width: 100%,
    height: 5.4cm,
    stroke: 1pt + luma(170),
    radius: 6pt,
    inset: 14pt,
    {
      box(
        fill: if area == "p" { palette.dup-fill } else { palette.unique-fill },
        radius: 4pt,
        inset: (x: 7pt, y: 4pt),
        text(size: 13pt, if area == "p" [Protótipo] else [Avaliação]),
      )
      v(0.3cm)
      text(size: 19pt, weight: "bold", title)
      v(0.15cm)
      text(size: 15pt, fill: luma(70), body)
    },
  )
  #grid(
    columns: (1fr, 1fr, 1fr),
    column-gutter: 0.5cm,
    row-gutter: 0.45cm,
    tile("p", [Extensões mais fiéis], [preservar a localidade e os duplicados]),
    tile("p", [Semelhança entre blocos], [blocos quase iguais, como em _backups_]),
    tile("a", [Mais máquinas e execuções], [variabilidade entre execuções]),
    tile("a", [Espaço em disco e latência], [quando atuam as otimizações]),
    tile("a", [Abaixo da saturação], [diferenças na latência, e não no débito]),
    tile("a", [_Traces_ recentes], [menos dependência da extensão]),
  )
][
  - Protótipo:
    - estratégias de extensão que preservem melhor as propriedades do _trace_;
    - semelhança parcial entre blocos (_backups_ sucessivos, imagens de máquinas virtuais), hoje tratados como únicos, o que deixa por avaliar os sistemas que guardam só as diferenças.
  - Avaliação:
    - outras máquinas, dispositivos e sistemas, com execuções independentes repetidas: separar a variabilidade entre execuções da estabilidade dentro de cada uma;
    - comparações que difiram numa só propriedade (ex. `compress` com redução nula; `compress` e `dedup` com a mesma compressibilidade média);
    - medir o espaço ocupado em disco e separar a latência do dispositivo da latência da ferramenta;
    - interfaces abaixo da saturação, onde as diferenças aparecem na latência;
    - Btrfs em execuções longas, para o bees atuar dentro da janela de medição;
    - _traces_ recentes ou caracterização direta de cargas em produção.
]

#plain-slide(title: [Encerramento])[
  #align(center + horizon)[
    #text(size: 36pt, weight: "bold")[Obrigado!]
    #v(0.2cm)
    #text(size: 20pt)[Questões?]
    #v(0.8cm)
    #line(length: 40%, stroke: 1.3pt + palette.rule)
    #v(0.3cm)
    #text(size: 15pt)[#link("https://github.com/dsrhaslab/prismo")[github.com/dsrhaslab/prismo]]
    #v(1.2cm)
    #grid(
      columns: 2,
      column-gutter: 2cm,
      align: horizon,
      stack(dir: ltr, image("../report/logos/uminho/color/UM.jpg", height: 1.3cm), image("../report/logos/uminho/color/EE.jpg", height: 1.3cm)),
      image("logos/inesctec.png", height: 1cm),
    )
  ]
  #place(bottom + center, dy: -0.3cm, text(size: 9.5pt, fill: luma(100))[Os primeiros três meses deste trabalho foram apoiados por uma Bolsa de Iniciação à Investigação (BII) do INESC TEC, \ concurso AE2025-0401, financiada por fundos nacionais através da FCT (UID/50014/2023).])
][
  Perguntas prováveis:
  - *Porque é que os duplicados não melhoram o ZFS?* Menor compressibilidade da `dedup` (22% contra 30%) e execução limitada pelo anfitrião (5× CPU, ~60 GiB). Sem o espaço em disco não dá para separar.
  - *Porque é que o FIO é 2× mais rápido nas assíncronas?* A latência do Prismo duplica, igual em io_uring e libaio. Geradores e canal excluídos; hipótese do ciclo do consumidor, a confirmar com instrumentação.
  - *Porque é que a regressão falha?* O identificador de bloco é um _hash_, sem relação linear com o _offset_.
  - *Uma só execução por configuração chega?* A dispersão é medida nas séries por segundo; a variabilidade entre execuções fica para trabalho futuro.
  - *Porquê os _traces_ do FIU?* São praticamente os únicos públicos com assinaturas de conteúdo.
  - *Porque é que o SPDK perde nas sequenciais?* Provavelmente a configuração de _reactors_ (4 núcleos, 8 _threads_) não favorece um produtor sequencial; acontece também no FIO.
  - *Porquê `recordsize` 4 KiB no ZFS?* Para que blocos duplicados de 4 KiB deem _records_ idênticos; com o valor por omissão a deduplicação não atuaria.
]

// ===========================================================================
// Anexos
// ===========================================================================

#section[Anexos]

#slide(title: [Cargas da Campanha Experimental])[
  #set text(size: 14pt)
  #align(center, table(
    columns: (auto, auto, 1fr, 1.3fr),
    inset: (x: 6pt, y: 4.6pt),
    align: horizon + left,
    fill: (x, y) => if y == 0 { luma(225) },
    table.header([*\#*], [*Nome*], [*Dimensão isolada*], [*Parâmetros principais*]),
    [01], [`seqwrite`], [Débito sequencial de escrita], [Escrita, sequencial, conteúdo constante],
    [02], [`seqread`], [Débito sequencial de leitura], [Leitura, sequencial, conteúdo constante],
    [03], [`seqwrite64`], [Tamanho do bloco], [Escrita, sequencial, blocos de 64 KiB],
    [04], [`randread`], [Acesso aleatório], [Leitura, aleatório],
    [05], [`randrw`], [Contenção entre leituras e escritas], [50/50 leitura e escrita, aleatório],
    [06], [`zipfrw`], [Localidade de acesso], [50/50 leitura e escrita, Zipf(0.9)],
    [07], [`seqwrite90`], [Rácio assimétrico], [90/10 escrita e leitura, sequencial],
    [08], [`fsync`], [Custo da durabilidade], [`fsync` a cada 1024 escritas],
    [09], [`randrw3j`], [Paralelismo], [50/50 leitura e escrita, aleatório, 3 _jobs_],
    [10], [`compress`], [Compressibilidade isolada], [Zipf(0.9), três níveis de compressão],
    [11], [`dedup`], [Duplicados e compressibilidade], [Zipf(0.9), três níveis de duplicados e compressão],
    [12], [`hybaccess`], [Localidade real, operações sintéticas], [Acessos do _trace_ homes, 70/30 leitura e escrita],
    [13], [`hybops`], [Operações reais, acessos sintéticos], [Operações do _trace_ cheetah, Zipf(0.9)],
    [14], [`homes`], [Servidor de ficheiros], [_Trace_ homes, extensão por repetição],
    [15], [`webmail`], [Servidor de _webmail_], [_Trace_ webmail, amostragem e regressão],
  ))
][
  - Cada carga isola exatamente uma dimensão face à anterior, para que as diferenças se possam atribuir a um único fator.
  - Cada uma é replicada nas quatro interfaces: 60 configurações.
]

#slide(title: [Latência p99 por Carga])[
  #align(center, bars("validation-p99.csv", ylabel: [Latência p99 (µs)], width: 21.5cm, height: 8.4cm, ylim: (0, 250)))
  #v(0.1cm)
  #align(center, text(size: 15pt)[NVMe, POSIX · cauda mais pesada nas cargas com escritas e concorrência])
][
  - O percentil 99 é calculado sobre a execução completa, por isso não tem barra de dispersão.
  - O Prismo tem uma cauda mais pesada nas cargas que combinam escritas com concorrência, chegando ao dobro do FIO; nas sequenciais inverte-se a seu favor.
  - Causa: o mesmo produtor-consumidor que dá vantagem no débito. A fila bloqueia o produtor quando está cheia e penaliza os pedidos que aguardam, sem afetar o débito agregado.
  - Compromisso: o Prismo privilegia a ocupação do dispositivo em detrimento da previsibilidade de cada pedido.
]

#slide(title: [Repartição do Tempo de CPU])[
  #align(center, cpu-stack(width: 21.5cm, height: 8.4cm))
  #v(0.1cm)
  #align(center, text(size: 15pt)[Modo utilizador ≤ 0.77% · espera por E/S domina])
][
  - Prismo sobre NVMe com POSIX. O que falta até 100% é tempo ocioso (mais de 95% com um _job_, porque a máquina tem 96 _threads_).
  - A espera por E/S representa entre 29% e 48% do tempo ativo com um _job_ e 70% na `randrw3j`.
  - O modo utilizador, onde decorre a geração, não passa de 0.77% e fica sempre abaixo do modo sistema: o custo é dominado pelas chamadas ao sistema do POSIX, e não pela lógica do Prismo.
]

#slide(title: [Latência nas Interfaces Assíncronas])[
  #align(center, grid(
    columns: (auto, auto),
    column-gutter: 1.5cm,
    align: horizon + left,
    bars("interfaces-lat-wl04.csv", ylabel: [Latência média (µs), `randread`], width: 12cm, height: 8.4cm, ylim: (0, 760)),
    [
      #set text(size: 19pt)
      - POSIX: iguais
      - Assíncronas: Prismo 2×
      - Hipótese: o consumidor
    ],
  ))
][
  - Em POSIX, o Prismo e o FIO coincidem ao décimo de microssegundo: sem pedidos pendentes, são equivalentes.
  - Nas assíncronas a latência do Prismo duplica, e é praticamente igual no io_uring e no libaio, duas implementações completamente diferentes: o estrangulamento é anterior à interface.
  - Excluídos: os geradores (duas ordens de grandeza de folga), a profundidade da fila (igual) e o canal produtor-consumidor (10.2 M ops/s não bloqueante, 9.99 M bloqueante, mais de 50× o necessário).
  - Resta o ciclo do consumidor, que alterna entre submeter e recolher numa única _thread_. Por confirmar, porque a latência reportada não separa o tempo no dispositivo do tempo dentro do Prismo.
]

#slide(title: [Evolução dos Acessos no _Trace_ homes])[
  #align(center, trace-lines("traces-offsets.csv", ylabel: [_Offset_ acedido (GiB)], width: 17cm, height: 8.4cm))
][
  - Durante a reprodução: quase metade dos pontos perto dos 328 GiB e os restantes espalhados entre 1 GiB e 431 GiB, uma alternância entre concentração e dispersão que as distribuições convencionais dificilmente produzem.
  - A repetição e a amostragem desenham nuvens parecidas, mas só a repetição mantém a ordem. A amostragem sorteia de novo os endereços, separando blocos que o servidor acedia em instantes próximos, precisamente o que as _caches_ exploram.
  - A regressão desenha uma reta: parte dos 357 GiB e recua 775.8 KiB por pedido (passo médio negativo), um varrimento sequencial inverso.
]
