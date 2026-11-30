import "./load-env.mjs";

const config = {
  serverExternalPackages: ["pg"],
  turbopack: { root: import.meta.dirname },
};

export default config;
