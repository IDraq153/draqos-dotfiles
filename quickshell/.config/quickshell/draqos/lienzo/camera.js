.pragma library
// Camino de una camara entre dos vistas [x, y, ancho visto]: se aleja lo justo para
// recorrer la distancia y se acerca al llegar, en un solo movimiento.
// Es la formula de Van Wijk y Nuij (la misma de d3-interpolate).
function path(from, to, rho) {
    const [ux0, uy0, w0] = from, [ux1, uy1, w1] = to;
    const dx = ux1 - ux0, dy = uy1 - uy0, d2 = dx * dx + dy * dy;
    const rho2 = rho * rho, rho4 = rho2 * rho2;
    if (d2 < 1) {
        const S = Math.log(w1 / w0) / rho;
        return { length: Math.abs(S), at: t => [ux0 + t * dx, uy0 + t * dy, w0 * Math.exp(rho * t * S)] };
    }
    const d1 = Math.sqrt(d2);
    const b0 = (w1 * w1 - w0 * w0 + rho4 * d2) / (2 * w0 * rho2 * d1);
    const b1 = (w1 * w1 - w0 * w0 - rho4 * d2) / (2 * w1 * rho2 * d1);
    const r0 = Math.log(Math.sqrt(b0 * b0 + 1) - b0);
    const r1 = Math.log(Math.sqrt(b1 * b1 + 1) - b1);
    const S = (r1 - r0) / rho;
    return {
        length: Math.abs(S),
        at: t => {
            const s = t * S, c = Math.cosh(r0);
            const u = w0 / (rho2 * d1) * (c * Math.tanh(rho * s + r0) - Math.sinh(r0));
            return [ux0 + u * dx, uy0 + u * dy, w0 * c / Math.cosh(rho * s + r0)];
        }
    };
}
