## TypeScript Actor in a monorepo

<!-- This is an Apify template readme -->

Add a TypeScript (Node.js) Actor to a repository that uses [npm workspaces](https://docs.npmjs.com/cli/using-npm/workspaces). The Actor can import code shared with your other packages, and its Dockerfile builds it from the repository root.

## Included features

- **[Apify SDK](https://docs.apify.com/sdk/js/)** - a toolkit for building [Actors](https://apify.com/actors)
- **[Crawlee](https://crawlee.dev/)** - web scraping and browser automation library
- **Workspace-aware Dockerfile** - builds the Actor from the repository root, or from its own folder when it's used on its own

## How it works

Insert your own code between `await Actor.init()` and `await Actor.exit()` in `src/main.ts`.

## Repository layout

```text
my-repo/
├── package.json        "workspaces": ["actors/*", "packages/*"]
├── package-lock.json
├── .dockerignore
├── actors/
│   └── my-actor/       this Actor
└── packages/
    └── shared/         code that your Actors import
```

1. Add the Actor's folder to `workspaces` in the root `package.json`. A pattern like `actors/*` covers every Actor.
2. Run `npm install` in the repository root. If the Actor's folder has its own `node_modules` or `package-lock.json`, delete them: the root ones replace them.
3. To use a shared package, add it to the Actor's `dependencies`, for example `"@my-repo/shared": "*"`, and import it like any other package.
4. Add a `.dockerignore` to the repository root, for example with `**/node_modules`, `**/dist`, and `**/storage`. When the repository root is the build context, Docker reads only that file, not the Actor's own `.dockerignore`.

npm ignores `.npmrc` files in workspace folders, so put settings such as `min-release-age=1` in the root `.npmrc`.

## Build from the repository root

Set `dockerContextDir` in `.actor/actor.json` to the repository root, relative to the `.actor` folder. For `actors/my-actor`, add:

```json
"dockerContextDir": "../../.."
```

`apify create my-actor --template ts-monorepo --into actors` sets it for you once that CLI option is released.

The Apify platform passes the Actor's path inside the build context, here `actors/my-actor`, as the `ACTOR_PATH_IN_DOCKER_CONTEXT` build argument. The Dockerfile installs the dependencies of the root and this Actor, then builds and runs the Actor from its folder. To build the image locally, run this in the repository root:

```bash
docker build -f actors/my-actor/Dockerfile --build-arg ACTOR_PATH_IN_DOCKER_CONTEXT=actors/my-actor .
```

Without `dockerContextDir`, the Actor's folder is the build context, so the Actor builds as a standalone project without your shared packages.

## Deploy

- **Apify CLI**: run `apify push` in the Actor's folder. Apify CLI 1.12.0 or newer uploads the whole Git repository when `dockerContextDir` points above the Actor's folder.
- **Git repository**: set the Actor's source to `https://github.com/<you>/<repo>#<branch>:actors/<name>`. Read more about [source types](https://docs.apify.com/platform/actors/development/deployment/source-types).

Neither path uploads gitignored files such as `dist` and `node_modules`, so the Dockerfile installs and builds everything the Actor needs. It builds only the Actor itself: if a shared package has a build step of its own, add it to the `builder` stage and copy its output to the final image.

## Resources

- [npm workspaces](https://docs.npmjs.com/cli/using-npm/workspaces)
- [Example Actor monorepo](https://github.com/apify/actor-monorepo-example)
- [actor.json reference](https://docs.apify.com/platform/actors/development/actor-definition/actor-json), including `dockerContextDir`
- [Node.js tutorials](https://docs.apify.com/academy/node-js) in Academy
