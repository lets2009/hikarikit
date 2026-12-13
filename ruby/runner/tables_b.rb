# frozen_string_literal: true

# JP Hikari Kit Ruby 版の実行役: 拡充の新しいモジュール（グループ B）の関数の表。
# 関数 id => [引数の型の並び, 戻り値の型, 呼び出し]。取り決めは docs/runner-protocol.md・docs/porting-guide-4.md。
# runner.rb から読み込まれ、EXPANSION_LOADERS_B（モジュール id, lib/hikarikit/ のファイル名, 表を作るメソッド）で登録する。
# 手本は python/runner/runner.py の _<モジュール>()。

module HikariKitRunner
  module_function

  def stats_table
    stats_ = HikariKit::Stats::Stats
    {
      'stats.basic.count' => ['list:string', 'int', ->(a) { stats_.count(a) }],
      'stats.basic.sum' => ['list:string', 'string', ->(a) { stats_.sum(a) }],
      'stats.basic.min' => ['list:string', 'string', ->(a) { stats_.min(a) }],
      'stats.basic.max' => ['list:string', 'string', ->(a) { stats_.max(a) }],
      'stats.basic.range' => ['list:string', 'string', ->(a) { stats_.range(a) }],
      'stats.basic.mean' => ['list:string int enum', 'string', ->(a, b, c) { stats_.mean(a, b, c) }],
      'stats.basic.median' => ['list:string int enum', 'string', ->(a, b, c) { stats_.median(a, b, c) }],
      'stats.basic.mode' => ['list:string enum', 'string', ->(a, b) { stats_.mode(a, b) }],
      'stats.basic.modes' => ['list:string', 'list:string', ->(a) { stats_.modes(a) }],
      'stats.basic.quantile' => ['list:string string enum int enum', 'string', ->(a, b, c, d, e) { stats_.quantile(a, b, c, d, e) }],
      'stats.basic.iqr' => ['list:string enum int enum', 'string', ->(a, b, c, d) { stats_.iqr(a, b, c, d) }],
      'stats.basic.variance' => ['list:string enum int enum', 'string', ->(a, b, c, d) { stats_.variance(a, b, c, d) }],
      'stats.basic.stddev' => ['list:string enum int enum', 'string', ->(a, b, c, d) { stats_.stddev(a, b, c, d) }],
      'stats.basic.covariance' => ['list:string list:string enum int enum', 'string', ->(a, b, c, d, e) { stats_.covariance(a, b, c, d, e) }],
      'stats.basic.weighted_mean' => ['list:string list:string int enum', 'string', ->(a, b, c, d) { stats_.weighted_mean(a, b, c, d) }],
      'stats.basic.sqrt' => ['string int enum', 'string', ->(a, b, c) { stats_.sqrt(a, b, c) }],
      'stats.basic.round' => ['string int enum', 'string', ->(a, b, c) { stats_.round(a, b, c) }]
    }
  end

  def ranking_table
    rank_ = HikariKit::Ranking::Rank
    abc_ = HikariKit::Ranking::Abc
    {
      'ranking.rank.rank' => ['list:string enum enum', 'list:string', ->(a, b, c) { rank_.rank(a, b, c) }],
      'ranking.rank.rank_table' => ['table enum enum', 'table', ->(a, b, c) { rank_.rank_table(a, b, c) }],
      'ranking.rank.top_n' => ['table int enum bool', 'table', ->(a, b, c, d) { rank_.top_n(a, b, c, d) }],
      'ranking.rank.percent_rank' => ['list:string string int enum', 'string', ->(a, b, c, d) { rank_.percent_rank(a, b, c, d) }],
      'ranking.rank.deviation_score' => ['list:string int enum', 'list:string', ->(a, b, c) { rank_.deviation_score(a, b, c) }],
      'ranking.abc.classify' => ['table string', 'table', ->(a, b) { abc_.classify(a, b) }],
      'ranking.abc.summary' => ['table int enum', 'table', ->(a, b, c) { abc_.summary(a, b, c) }],
      'ranking.abc.pareto_count' => ['list:string string', 'int', ->(a, b) { abc_.pareto_count(a, b) }]
    }
  end

  def aggregate_table
    period_ = HikariKit::Aggregate::Period
    age_ = HikariKit::Aggregate::Age
    histogram_ = HikariKit::Aggregate::Histogram
    cross_ = HikariKit::Aggregate::Cross
    group_ = HikariKit::Aggregate::Group
    {
      'aggregate.period.period_of' => ['string enum string', 'string', ->(a, b, c) { period_.period_of(a, b, c) }],
      'aggregate.period.list_periods' => ['string string enum string', 'list:string', ->(a, b, c, d) { period_.list_periods(a, b, c, d) }],
      'aggregate.period.by_period' => ['table enum string', 'table', ->(a, b, c) { period_.by_period(a, b, c) }],
      'aggregate.age.age_band' => ['int int int', 'string', ->(a, b, c) { age_.age_band(a, b, c) }],
      'aggregate.age.by_age_band' => ['list:string string int int', 'table', ->(a, b, c, d) { age_.by_age_band(a, b, c, d) }],
      'aggregate.histogram.bins' => ['list:string string', 'table', ->(a, b) { histogram_.bins(a, b) }],
      'aggregate.histogram.class_of' => ['string string string int', 'list:string', ->(a, b, c, d) { histogram_.class_of(a, b, c, d) }],
      'aggregate.cross.crosstab' => ['table string', 'table', ->(a, b) { cross_.crosstab(a, b) }],
      'aggregate.group.group_by' => ['table string', 'table', ->(a, b) { group_.group_by(a, b) }]
    }
  end

  def ratio_table
    rate_ = HikariKit::Ratio::Rate
    series_ = HikariKit::Ratio::Series
    {
      'ratio.rate.percent' => ['string string enum int enum', 'string', ->(a, b, c, d, e) { rate_.percent(a, b, c, d, e) }],
      'ratio.rate.share' => ['list:string int enum', 'list:string', ->(a, b, c) { rate_.share(a, b, c) }],
      'ratio.rate.share_fit' => ['list:string int', 'list:string', ->(a, b) { rate_.share_fit(a, b) }],
      'ratio.rate.growth' => ['string string int enum', 'string', ->(a, b, c, d) { rate_.growth(a, b, c, d) }],
      'ratio.rate.achievement' => ['string string string int enum', 'string', ->(a, b, c, d, e) { rate_.achievement(a, b, c, d, e) }],
      'ratio.rate.contribution' => ['list:string list:string enum int enum', 'list:string', ->(a, b, c, d, e) { rate_.contribution(a, b, c, d, e) }],
      'ratio.rate.series_change' => ['table int int enum', 'table', ->(a, b, c, d) { rate_.series_change(a, b, c, d) }],
      'ratio.series.moving_average' => ['list:string int int int enum', 'list:string', ->(a, b, c, d, e) { series_.moving_average(a, b, c, d, e) }],
      'ratio.series.cumulative' => ['list:string', 'list:string', ->(a) { series_.cumulative(a) }],
      'ratio.series.cumulative_share' => ['list:string int enum', 'list:string', ->(a, b, c) { series_.cumulative_share(a, b, c) }],
      'ratio.series.index' => ['list:string int int enum', 'list:string', ->(a, b, c, d) { series_.index(a, b, c, d) }]
    }
  end

  def tree_table
    tree_ = HikariKit::Tree::Tree
    {
      'tree.tree.check' => ['table', 'table', ->(a) { tree_.check(a) }],
      'tree.tree.has_cycle' => ['table', 'bool', ->(a) { tree_.has_cycle(a) }],
      'tree.tree.cycle_members' => ['table', 'list:string', ->(a) { tree_.cycle_members(a) }],
      'tree.tree.roots' => ['table', 'list:string', ->(a) { tree_.roots(a) }],
      'tree.tree.orphans' => ['table', 'list:string', ->(a) { tree_.orphans(a) }],
      'tree.tree.children' => ['table string', 'list:string', ->(a, b) { tree_.children(a, b) }],
      'tree.tree.descendants' => ['table string bool', 'list:string', ->(a, b, c) { tree_.descendants(a, b, c) }],
      'tree.tree.ancestors' => ['table string', 'list:string', ->(a, b) { tree_.ancestors(a, b) }],
      'tree.tree.path' => ['table string string', 'string', ->(a, b, c) { tree_.path(a, b, c) }],
      'tree.tree.depth' => ['table string enum', 'int', ->(a, b, c) { tree_.depth(a, b, c) }],
      'tree.tree.is_leaf' => ['table string', 'bool', ->(a, b) { tree_.is_leaf(a, b) }],
      'tree.tree.leaves' => ['table', 'list:string', ->(a) { tree_.leaves(a) }],
      'tree.tree.subtree_size' => ['table string', 'int', ->(a, b) { tree_.subtree_size(a, b) }],
      'tree.tree.is_descendant' => ['table string string', 'bool', ->(a, b, c) { tree_.is_descendant(a, b, c) }],
      'tree.tree.lowest_common_ancestor' => ['table string string', 'string', ->(a, b, c) { tree_.lowest_common_ancestor(a, b, c) }],
      'tree.tree.would_cycle' => ['table string string', 'bool', ->(a, b, c) { tree_.would_cycle(a, b, c) }],
      'tree.tree.dfs_order' => ['table enum', 'table', ->(a, b) { tree_.dfs_order(a, b) }],
      'tree.tree.rollup' => ['table enum', 'table', ->(a, b) { tree_.rollup(a, b) }]
    }
  end

  def hiercode_table
    hiercode_ = HikariKit::Hiercode::HierCode
    {
      'hiercode.code.validate' => ['string string', 'bool', ->(a, b) { hiercode_.validate(a, b) }],
      'hiercode.code.level' => ['string string', 'int', ->(a, b) { hiercode_.level(a, b) }],
      'hiercode.code.segments' => ['string string', 'list:string', ->(a, b) { hiercode_.segments(a, b) }],
      'hiercode.code.join' => ['list:string string', 'string', ->(a, b) { hiercode_.join(a, b) }],
      'hiercode.code.parent' => ['string string', 'string', ->(a, b) { hiercode_.parent(a, b) }],
      'hiercode.code.ancestors' => ['string string', 'list:string', ->(a, b) { hiercode_.ancestors(a, b) }],
      'hiercode.code.is_ancestor' => ['string string string', 'bool', ->(a, b, c) { hiercode_.is_ancestor(a, b, c) }],
      'hiercode.code.sort' => ['list:string string', 'list:string', ->(a, b) { hiercode_.sort(a, b) }],
      'hiercode.code.to_table' => ['list:string string', 'table', ->(a, b) { hiercode_.to_table(a, b) }],
      'hiercode.code.from_table' => ['table string', 'table', ->(a, b) { hiercode_.from_table(a, b) }],
      'hiercode.code.next_sibling' => ['list:string string string enum', 'string', ->(a, b, c, d) { hiercode_.next_sibling(a, b, c, d) }]
    }
  end

  def report_table
    break_ = HikariKit::Report::Break
    page_ = HikariKit::Report::Page
    format_ = HikariKit::Report::Format
    {
      'report.break.insert_totals' => ['table string', 'table', ->(a, b) { break_.insert_totals(a, b) }],
      'report.break.break_levels' => ['table string', 'list:int', ->(a, b) { break_.break_levels(a, b) }],
      'report.break.running_total' => ['table string', 'list:string', ->(a, b) { break_.running_total(a, b) }],
      'report.page.breaks' => ['list:string int string', 'list:int', ->(a, b, c) { page_.breaks(a, b, c) }],
      'report.page.numbers' => ['list:string int string', 'list:int', ->(a, b, c) { page_.numbers(a, b, c) }],
      'report.page.carry' => ['list:string list:int', 'table', ->(a, b) { page_.carry(a, b) }],
      'report.format.blank_repeats' => ['table string', 'table', ->(a, b) { format_.blank_repeats(a, b) }],
      'report.format.display_width' => ['string', 'int', ->(a) { format_.display_width(a) }],
      'report.format.fit' => ['string int enum enum', 'string', ->(a, b, c, d) { format_.fit(a, b, c, d) }],
      'report.format.amount' => ['string int enum bool bool', 'string', ->(a, b, c, d, e) { format_.amount(a, b, c, d, e) }]
    }
  end

  EXPANSION_LOADERS_B = [
    %w[stats stats stats_table],
    %w[ranking ranking ranking_table],
    %w[aggregate aggregate aggregate_table],
    %w[ratio ratio ratio_table],
    %w[tree tree tree_table],
    %w[hiercode hiercode hiercode_table],
    %w[report report report_table]
  ].map { |n, f, b| [n, f, b.to_sym] }.freeze
end
