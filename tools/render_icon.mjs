import fs from "node:fs";
import { Resvg } from "@resvg/resvg-js";

const [input, output] = process.argv.slice(2);
if (!input || !output) throw new Error("Usage: node render_icon.mjs input.svg output.png");
const svg = fs.readFileSync(input);
const rendered = new Resvg(svg, { fitTo: { mode: "width", value: 1024 } }).render();
fs.mkdirSync(output.substring(0, output.lastIndexOf("/")) || ".", { recursive: true });
fs.writeFileSync(output, rendered.asPng());
