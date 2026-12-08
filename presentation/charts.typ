// Gráficos dos slides, construídos a partir dos mesmos CSV das figuras da dissertação,
// com as mesmas cores por ferramenta mas com texto maior, adequado à projeção.

#import "@preview/lilaq:0.6.0" as lq
#import "theme.typ": palette

#let series-colors = (
  prismo: palette.prismo,
  fio: palette.fio,
  vdbench: palette.vdbench,
  configurado: rgb("#9a9a9a"),
  medido: palette.prismo,
  btrfs: palette.prismo,
  zfs: palette.fio,
)

#let series-labels = (
  prismo: [Prismo],
  fio: [FIO],
  vdbench: [Vdbench],
  configurado: [Configurado],
  medido: [Medido (Deltoide)],
  btrfs: [Btrfs],
  zfs: [ZFS],
)

#let workload-names = (
  "01": "seqwrite", "02": "seqread", "03": "seqwrite64", "04": "randread",
  "05": "randrw", "06": "zipfrw", "07": "seqwrite90", "08": "fsync",
  "09": "randrw3j", "10": "compress", "11": "dedup", "12": "hybaccess",
  "13": "hybops", "14": "homes", "15": "webmail",
)

#let category-labels = (
  posix: [POSIX], uring: [io_uring], aio: [libaio], spdk: [SPDK],
  btrfs: [Btrfs], zfs: [ZFS],
)

#let tick(label, size: 10pt) = {
  if label in workload-names {
    text(size: size, raw(workload-names.at(label)))
  } else if label in category-labels {
    text(size: size + 1pt, category-labels.at(label))
  } else {
    [#label]
  }
}

// Lê um CSV com o formato `chave,serie1,serie2,...,serie1_std,serie2_std,...`, ignorando as
// séries sem valores.
#let read-series(name) = {
  let table = csv("../report/data/" + name)
  let head = table.at(0)
  let rows = table.slice(1)
  let names = head.slice(1, 1 + int((head.len() - 1) / 2))
  (
    labels: rows.map(r => r.at(0)),
    series: names
      .enumerate()
      .filter(((i, n)) => rows.any(r => r.at(i + 1) != ""))
      .map(((i, n)) => (
        name: n,
        values: rows.map(r => if r.at(i + 1) == "" { 0.0 } else { float(r.at(i + 1)) }),
        errors: rows.map(r => {
          let k = i + 1 + names.len()
          if k >= r.len() or r.at(k) == "" { 0.0 } else { float(r.at(k)) }
        }),
      )),
  )
}

// Posição horizontal da barra `k` de `n` no grupo `x`, para colocar destaques sobre ela.
#let bar-x(x, k, n) = x + (k - (n - 1) / 2) * 0.8 / n

// Retângulo vermelho de destaque, em coordenadas dos dados.
#let mark(x0, x1, y0, y1, color: palette.mark) = lq.rect(
  x0,
  y0,
  width: x1 - x0,
  height: y1 - y0,
  stroke: 2pt + color,
  z-index: 30,
)

// Destaca o grupo de barras `x` (todas as séries), desde 0 até `top`.
#let mark-group(x, top, pad: 0.06) = mark(x - 0.4 - pad, x + 0.4 + pad, 0, top)

// Destaca a barra `k` de `n` no grupo `x`.
#let mark-bar(x, k, n, top, pad: 0.04) = {
  let w = 0.8 / n
  let c = bar-x(x, k, n)
  mark(c - w / 2 - pad, c + w / 2 + pad, 0, top)
}

// Barras agrupadas por série, com o desvio padrão da série temporal como barra de erro.
// `extra` recebe elementos adicionais (destaques, linhas) a desenhar sobre o gráfico.
#let bars(
  name,
  ylabel: none,
  xlabel: none,
  width: 20cm,
  height: 7cm,
  ylim: auto,
  legend: true,
  tick-size: 11pt,
  size: 12pt,
  only-series: none,
  only-rows: none,
  extra: (),
) = {
  let data = read-series(name)
  if only-rows != none {
    let keep = data.labels.enumerate().filter(((i, l)) => only-rows.contains(l)).map(((i, l)) => i)
    data.labels = keep.map(i => data.labels.at(i))
    data.series = data.series.map(s => (
      name: s.name,
      values: keep.map(i => s.values.at(i)),
      errors: keep.map(i => s.errors.at(i)),
    ))
  }
  let series = if only-series == none { data.series } else {
    data.series.filter(s => only-series.contains(s.name))
  }
  let n = series.len()
  let bw = 0.8 / n
  let xs = range(data.labels.len())

  set text(size: size)
  show lq.selector(lq.legend): set grid(columns: 2 * n, column-gutter: 0.7em)
  lq.diagram(
    width: width,
    height: height,
    xlabel: xlabel,
    ylabel: ylabel,
    ylim: ylim,
    xlim: (-0.5, data.labels.len() - 0.5),
    legend: if legend == true { (position: bottom + center, dy: -100%, pad: 5pt, fill: none, stroke: none) } else if (
      type(legend) == alignment
    ) { (position: legend) } else { none },
    xaxis: (ticks: xs.zip(data.labels.map(l => tick(l, size: tick-size))), subticks: none),
    yaxis: (exponent: 0),
    ..series
      .enumerate()
      .map(((k, s)) => lq.bar(
        xs.map(x => bar-x(x, k, n)),
        s.values,
        width: bw,
        fill: series-colors.at(s.name),
        stroke: 0.6pt + luma(40),
        label: series-labels.at(s.name),
      )),
    ..series
      .enumerate()
      .filter(((k, s)) => s.errors.any(e => e > 0))
      .map(((k, s)) => lq.plot(
        xs.map(x => bar-x(x, k, n)),
        s.values,
        yerr: s.errors,
        color: black,
        stroke: none,
        mark-size: 3pt,
      )),
    ..extra,
  )
}

// Barras horizontais com o débito de cada variante de um componente do Prismo.
#let component-bars(category, title: none, width: 7.4cm, height: 2.8cm) = {
  let rows = csv("../report/data/components.csv").slice(1).filter(r => r.at(0) == category)
  let ys = range(rows.len())
  set text(size: 11pt)
  lq.diagram(
    width: width,
    height: height,
    title: text(size: 12pt, weight: "bold", if title == none { category } else { title }),
    xlim: (0, calc.max(..rows.map(r => float(r.at(2)))) * 1.34),
    xaxis: (exponent: 0),
    yaxis: (ticks: ys.zip(rows.map(r => [#r.at(1)])), subticks: none),
    lq.hbar(rows.map(r => float(r.at(2))), ys, width: 0.62, fill: palette.prismo),
    ..rows.enumerate().map(((i, r)) => lq.place(
      float(r.at(2)),
      i,
      align: left + horizon,
      pad(left: 3pt, text(size: 9.5pt, r.at(2))),
    )),
  )
}

// Séries temporais das três estratégias de extensão de um trace, com a fase de reprodução
// desenhada uma só vez e uma linha vertical no instante em que o ficheiro se esgota.
#let extension-colors = (
  repeat: rgb("#1f4e79"),
  sample: rgb("#e08214"),
  regression: rgb("#c0262d"),
)
#let extension-strokes = (
  repeat: (thickness: 1pt),
  sample: (thickness: 1pt, dash: (3pt, 1.5pt)),
  regression: (thickness: 1.6pt, dash: "dash-dotted"),
)
#let extension-labels = (repeat: [Repetição], sample: [Amostragem], regression: [Regressão])

#let trace-lines(
  name,
  ylabel: none,
  xlabel: [Milhares de pedidos submetidos],
  width: 17cm,
  height: 7cm,
  strategies: ("repeat", "sample", "regression"),
  ylim: auto,
  extra: (),
) = {
  let rows = csv("../report/data/" + name).slice(1)
  let all = ("repeat", "sample", "regression")
  let xs = rows.map(r => float(r.at(0)))
  let cut = rows.position(r => r.at(1) == "extensao")

  set text(size: 12pt)
  lq.diagram(
    width: width,
    height: height,
    xlabel: xlabel,
    ylabel: ylabel,
    ylim: ylim,
    xlim: (xs.first(), xs.last()),
    legend: (position: left + top, dx: 100% + 4pt, pad: 0pt),
    lq.plot(
      xs.slice(0, cut + 1),
      rows.slice(0, cut + 1).map(r => float(r.at(2))),
      mark: none,
      color: luma(100),
      stroke: 1pt,
      label: [Reprodução],
    ),
    ..all
      .enumerate()
      .filter(((i, e)) => strategies.contains(e))
      .map(((i, e)) => lq.plot(
        xs.slice(cut),
        rows.slice(cut).map(r => if r.at(i + 2) == "" { 0.0 } else { float(r.at(i + 2)) }),
        mark: none,
        color: extension-colors.at(e),
        stroke: extension-strokes.at(e),
        label: extension-labels.at(e),
      )),
    lq.vlines(xs.at(cut), stroke: (paint: luma(60), dash: "dashed", thickness: 1pt)),
    ..extra,
  )
}

// Repartição do tempo de CPU por estado, em barras empilhadas.
#let cpu-stack(width: 20cm, height: 6.5cm) = {
  let rows = csv("../report/data/validation-cpu-types.csv").slice(1)
  let xs = range(rows.len())
  let states = (
    (rgb("#1f4e79"), [Utilizador]),
    (rgb("#5b9bd5"), [Sistema]),
    (rgb("#e08214"), [Espera por E/S]),
  )
  let running = rows.map(_ => 0.0)
  let layers = ()
  for (i, st) in states.enumerate() {
    let base = running
    running = running.zip(rows.map(r => float(r.at(i + 1)))).map(((a, b)) => a + b)
    layers.push((base, running, st))
  }
  set text(size: 12pt)
  show lq.selector(lq.legend): set grid(columns: 6, column-gutter: 0.7em)
  lq.diagram(
    width: width,
    height: height,
    ylabel: [Tempo de CPU (%)],
    ylim: (0, calc.max(..running) * 1.08),
    legend: (position: bottom + center, dy: -100%, pad: 5pt, fill: none, stroke: none),
    xaxis: (ticks: xs.zip(rows.map(r => tick(r.at(0)))), subticks: none),
    ..layers.map(((base, top, st)) => lq.bar(
      xs,
      top,
      base: base,
      width: 0.6,
      fill: st.at(0),
      stroke: 0.6pt + luma(40),
      label: st.at(1),
    )),
  )
}

// Linha horizontal de referência, com a etiqueta encostada à direita do gráfico.
// Com `outside`, a etiqueta fica à direita da área de dados, para não ser tapada pelas barras.
#let reference(y, label, x, outside: false) = (
  lq.hlines(y, stroke: (paint: luma(70), dash: "dashed", thickness: 1pt), z-index: 25),
  if outside {
    lq.place(x, y, align: left + horizon, pad(left: 6pt, text(size: 12pt, fill: luma(50), label)))
  } else {
    lq.place(x, y, align: right + bottom, pad(bottom: 3pt, right: 3pt, text(size: 11pt, fill: luma(50), label)))
  },
)
