import { defineConfig, type DummyRuleMap } from 'oxlint'

// Only oxlint's native rules, no ESLint packages: typescript-eslint's rules are ported by the
// `typescript` plugin (the type-aware ones run in tsgolint), and the React Compiler rules of
// eslint-plugin-react-hooks by the `react` plugin.
//
// The categories below turn on most of what typescript-eslint's strict-type-checked and
// stylistic-type-checked presets did. These are the preset rules oxlint files under
// `restriction`, `style` or `nursery` instead, kept on by name.
const FROM_PRESETS: DummyRuleMap = {
  'no-empty': 'error',
  'no-regex-spaces': 'error',
  'no-useless-assignment': 'error',
  'no-var': 'error',
  'prefer-const': 'error',
  'prefer-rest-params': 'error',
  'prefer-spread': 'error',
  'react/no-unknown-property': 'error',
  'react/require-render-return': 'error',
  'typescript/adjacent-overload-signatures': 'error',
  'typescript/array-type': 'error',
  'typescript/ban-tslint-comment': 'error',
  'typescript/class-literal-property-style': 'error',
  'typescript/consistent-generic-constructors': 'error',
  'typescript/consistent-indexed-object-style': 'error',
  'typescript/consistent-type-assertions': 'error',
  'typescript/consistent-type-definitions': 'error',
  'typescript/dot-notation': 'error',
  'typescript/no-dynamic-delete': 'error',
  'typescript/no-empty-object-type': 'error',
  'typescript/no-explicit-any': 'error',
  'typescript/no-inferrable-types': 'error',
  'typescript/no-invalid-void-type': 'error',
  'typescript/no-namespace': 'error',
  'typescript/no-non-null-assertion': 'error',
  'typescript/no-require-imports': 'error',
  'typescript/no-unnecessary-condition': 'error',
  'typescript/non-nullable-type-assertion-style': 'error',
  'typescript/prefer-find': 'error',
  'typescript/prefer-for-of': 'error',
  'typescript/prefer-function-type': 'error',
  'typescript/prefer-literal-enum-member': 'error',
  'typescript/prefer-optional-chain': 'error',
  'typescript/prefer-reduce-type-parameter': 'error',
  'typescript/prefer-regexp-exec': 'error',
  'typescript/prefer-return-this-type': 'error',
  'typescript/prefer-string-starts-ends-with': 'error',
  'typescript/unified-signatures': 'error',
  'typescript/use-unknown-in-catch-callback-variable': 'error',

  // The options strict-type-checked set, stricter than oxlint's defaults.
  'typescript/ban-ts-comment': ['error', { minimumDescriptionLength: 10 }],
  'typescript/restrict-plus-operands': [
    'error',
    {
      allowAny: false,
      allowBoolean: false,
      allowNullish: false,
      allowNumberAndString: false,
      allowRegExp: false,
    },
  ],
  'typescript/restrict-template-expressions': [
    'error',
    {
      allowAny: false,
      allowBoolean: false,
      allowNever: false,
      allowNullish: false,
      allowNumber: false,
      allowRegExp: false,
    },
  ],
  'typescript/return-await': ['error', 'error-handling-correctness-only'],
  'typescript/no-unused-vars': ['error', { ignoreRestSiblings: true }],
  // Vite's fast refresh keeps state across edits only in modules that export components alone.
  'react/only-export-components': [
    'error',
    { allowConstantExport: true, allowCompoundComponents: true },
  ],
  'react/unsupported-syntax': 'error',
  // The React Compiler rules skip a component or hook that suppresses any React rule, so a
  // suppression would silently switch all of them off there.
  'react/rule-suppression': 'error',
}

// The categories are broader than the presets were; this is where they're narrowed, with why.
const OVERRIDES: DummyRuleMap = {
  // Obsolete under the automatic JSX transform: JSX needs no `React` import.
  'react/react-in-jsx-scope': 'off',
  // TypeScript reports redeclarations itself.
  'no-redeclare': 'off',
  // typescript/only-throw-error does this with types.
  'no-throw-literal': 'off',
  // typescript-eslint keeps this out of `strict` on purpose: impractical at scale.
  'typescript/prefer-readonly-parameter-types': 'off',
  // tsc's `noImplicitReturns` (set in the tsconfigs) does this and understands exhaustive
  // switches over a union, which this rule flags for want of a final return.
  'typescript/consistent-return': 'off',
  // These count lines, classes or imports, which says nothing about a module being too big.
  'max-lines-per-function': 'off',
  'max-lines': 'off',
  'max-classes-per-file': 'off',
  'import/max-dependencies': 'off',
  // Stylesheets and fonts are imported for their side effects.
  'import/no-unassigned-import': 'off',
  // `undefined` passed or returned on purpose says so, e.g. a callback that ignores a failure.
  'unicorn/no-useless-undefined': 'off',
  // A helper is kept next to the component it serves, even when it could move to module scope.
  'unicorn/consistent-function-scoping': 'off',
  // Guards `.map(parseInt)`, where the callback also gets the index. Ours are typed
  // one-argument functions and type guards; an arrow around each would only add noise.
  'unicorn/no-array-callback-reference': 'off',
  // The status line is a live region in a header, not the result of a calculation (`<output>`).
  'jsx-a11y/prefer-tag-over-role': 'off',
  // An element of an id from useId is looked up with getElementById: as a selector, the id would need CSS.escape.
  'unicorn/prefer-query-selector': 'off',
  // The last callback of a chain has nobody to return to.
  'promise/always-return': ['error', { ignoreLastCallback: true }],
  // Grid columns take their renderers as props, created where the columns are defined.
  'react/no-unstable-nested-components': ['error', { allowAsProps: true }],
  // `== null` / `!= null` is the idiom for nullish checks. Everything else is strict.
  eqeqeq: ['error', 'always', { null: 'ignore' }],
  // A `default` covers what's left, e.g. a URL parameter that isn't set (null).
  'typescript/switch-exhaustiveness-check': ['error', { considerDefaultExhaustiveForUnions: true }],
}

export default defineConfig({
  ignorePatterns: ['dist'],
  env: { browser: true, es2024: true },
  // A plugin left out here runs none of its rules, whatever `categories` say.
  plugins: ['typescript', 'react', 'jsx-a11y', 'oxc', 'import', 'promise', 'unicorn'],
  categories: {
    correctness: 'error',
    suspicious: 'error',
    pedantic: 'error',
    perf: 'error',
  },
  settings: {
    react: { version: '19.3' },
  },
  rules: { ...FROM_PRESETS, ...OVERRIDES },
  overrides: [
    {
      // Where the server's JSON gets the types of the API: asserting is what this does.
      files: ['src/api.ts'],
      rules: { 'typescript/no-unsafe-type-assertion': 'off' },
    },
  ],
})
