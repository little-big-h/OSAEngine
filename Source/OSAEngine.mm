#include <BOSS.hpp>
#include <Expression.hpp>
#include <ExpressionUtilities.hpp>
#include <OSAKit/OSAKit.h>
#include <Utilities.hpp>
#include <Algorithm.hpp>

using std::string_literals::operator""s;
using boss::utilities::operator""_;
using boss::ComplexExpression;
using boss::Span;
using boss::Symbol;
using boss::algorithm::visitTransform;
using boss::algorithm::visitAccumulate;

using boss::Expression;
using namespace boss::expressions::generic;

static Expression evaluate(Expression&& e) {
  // return std::move(e);
  return visit(
      [](auto&& e) -> boss::Expression {
        if constexpr(isComplexExpression<decltype(e)>) {
          boss::ExpressionArguments args = e.getArguments();
          args = visitTransform(args, [](auto&& arg) -> boss::Expression {
            if constexpr(isComplexExpression<decltype(arg)>) {
              return evaluate(std::move(arg));
            } else {
              return std::forward<decltype(arg)>(arg);
            }
          });
          if(e.getHead() == Symbol("Plus")) {
            return visitAccumulate(std::move(args), 0L, [](auto&& state, auto&& arg) {
              if constexpr(std::is_same_v<std::decay_t<decltype(arg)>, long long>) {
                state += arg;
              }
              return state;
            });
          } else {
            return boss::ComplexExpression(e.getHead(), {}, std::move(args), {});
          }
        } else {
          return std::forward<decltype(e)>(e);
        }
      },
      std::move(e));
};

extern "C" BOSSExpression* evaluate(BOSSExpression* e) {
  return new BOSSExpression{.delegate = evaluate(std::move(e->delegate))};
};
