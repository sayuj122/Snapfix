use pyo3::prelude::*;

#[pyfunction]
fn apply_clahe(pixels: Vec<u8>, width: u32, height: u32, clip_limit: f64, tile_size: u32) -> PyResult<Vec<u8>> {
    let tile_size = if tile_size == 0 { 8 } else { tile_size };
    let clip_limit = if clip_limit <= 0.0 { 3.0 } else { clip_limit };

    let total = (width * height) as usize;
    if pixels.len() < total * 3 {
        return Err(pyo3::exceptions::PyValueError::new_err("pixel buffer too small for given dimensions"));
    }

    let mut l_channel: Vec<f64> = Vec::with_capacity(total);
    let mut a_channel: Vec<f64> = Vec::with_capacity(total);
    let mut b_channel: Vec<f64> = Vec::with_capacity(total);

    for i in 0..total {
        let r = pixels[i * 3] as f64 / 255.0;
        let g = pixels[i * 3 + 1] as f64 / 255.0;
        let b = pixels[i * 3 + 2] as f64 / 255.0;

        let (lv, av, bv) = rgb_to_lab(r, g, b);
        l_channel.push(lv);
        a_channel.push(av);
        b_channel.push(bv);
    }

    let l_min = 0.0_f64;
    let l_max = 100.0_f64;
    let mut l_norm: Vec<u8> = l_channel.iter().map(|&v| {
        ((v - l_min) / (l_max - l_min)).clamp(0.0, 1.0) as f64 * 255.0
    }).map(|v| v as u8).collect();

    clahe_on_channel(&mut l_norm, width, height, tile_size, clip_limit);

    for i in 0..total {
        l_channel[i] = l_norm[i] as f64 / 255.0 * (l_max - l_min) + l_min;
    }

    let mut result = vec![0u8; total * 3];
    for i in 0..total {
        let (r, g, b) = lab_to_rgb(l_channel[i], a_channel[i], b_channel[i]);
        result[i * 3] = (r * 255.0).clamp(0.0, 255.0) as u8;
        result[i * 3 + 1] = (g * 255.0).clamp(0.0, 255.0) as u8;
        result[i * 3 + 2] = (b * 255.0).clamp(0.0, 255.0) as u8;
    }

    Ok(result)
}

fn clahe_on_channel(data: &mut [u8], width: u32, height: u32, tile_size: u32, clip_limit: f64) {
    let cols = ((width + tile_size - 1) / tile_size) as usize;
    let rows = ((height + tile_size - 1) / tile_size) as usize;
    let tile_pixels = (tile_size * tile_size) as f64;
    let clip_count = (clip_limit * tile_pixels / 256.0).max(1.0) as u32;

    let mut mappings: Vec<Vec<[u8; 256]>> = Vec::with_capacity(rows);

    for tr in 0..rows {
        let mut row_maps: Vec<[u8; 256]> = Vec::with_capacity(cols);
        for tc in 0..cols {
            let y0 = (tr as u32 * tile_size).min(height);
            let y1 = ((tr as u32 + 1) * tile_size).min(height);
            let x0 = (tc as u32 * tile_size).min(width);
            let x1 = ((tc as u32 + 1) * tile_size).min(width);

            let mut hist = [0u32; 256];
            let mut count = 0u32;
            for y in y0..y1 {
                for x in x0..x1 {
                    let idx = (y * width + x) as usize;
                    hist[data[idx] as usize] += 1;
                    count += 1;
                }
            }

            let mut excess = 0u32;
            for h in hist.iter_mut() {
                if *h > clip_count {
                    excess += *h - clip_count;
                    *h = clip_count;
                }
            }
            let redistribute = excess / 256;
            let remainder = (excess % 256) as usize;
            for (i, h) in hist.iter_mut().enumerate() {
                *h += redistribute;
                if i < remainder {
                    *h += 1;
                }
            }

            let mut cdf = [0u8; 256];
            let mut sum = 0u32;
            let count_f = if count == 0 { 1.0 } else { count as f64 };
            for i in 0..256 {
                sum += hist[i];
                cdf[i] = ((sum as f64 / count_f) * 255.0).clamp(0.0, 255.0) as u8;
            }

            row_maps.push(cdf);
        }
        mappings.push(row_maps);
    }

    for y in 0..height {
        for x in 0..width {
            let idx = (y * width + x) as usize;
            let val = data[idx] as usize;

            let tr = (y as f64 / tile_size as f64 - 0.5).max(0.0);
            let tc = (x as f64 / tile_size as f64 - 0.5).max(0.0);

            let tr0 = (tr as usize).min(rows - 1);
            let tr1 = (tr0 + 1).min(rows - 1);
            let tc0 = (tc as usize).min(cols - 1);
            let tc1 = (tc0 + 1).min(cols - 1);

            let fy = tr - tr0 as f64;
            let fx = tc - tc0 as f64;

            let v00 = mappings[tr0][tc0][val] as f64;
            let v01 = mappings[tr0][tc1][val] as f64;
            let v10 = mappings[tr1][tc0][val] as f64;
            let v11 = mappings[tr1][tc1][val] as f64;

            let top = v00 * (1.0 - fx) + v01 * fx;
            let bot = v10 * (1.0 - fx) + v11 * fx;
            let result = top * (1.0 - fy) + bot * fy;

            data[idx] = result.clamp(0.0, 255.0) as u8;
        }
    }
}

#[pyfunction]
fn white_balance_gray_world(pixels: Vec<u8>, width: u32, height: u32) -> PyResult<Vec<u8>> {
    let total = (width * height) as usize;
    if pixels.len() < total * 3 {
        return Err(pyo3::exceptions::PyValueError::new_err("pixel buffer too small"));
    }

    let mut sum_r: f64 = 0.0;
    let mut sum_g: f64 = 0.0;
    let mut sum_b: f64 = 0.0;

    for i in 0..total {
        sum_r += pixels[i * 3] as f64;
        sum_g += pixels[i * 3 + 1] as f64;
        sum_b += pixels[i * 3 + 2] as f64;
    }

    let n = total as f64;
    let avg_r = sum_r / n;
    let avg_g = sum_g / n;
    let avg_b = sum_b / n;
    let avg_gray = (avg_r + avg_g + avg_b) / 3.0;

    let scale_r = if avg_r > 0.0 { avg_gray / avg_r } else { 1.0 };
    let scale_g = if avg_g > 0.0 { avg_gray / avg_g } else { 1.0 };
    let scale_b = if avg_b > 0.0 { avg_gray / avg_b } else { 1.0 };

    let mut result = vec![0u8; pixels.len()];
    for i in 0..total {
        result[i * 3] = (pixels[i * 3] as f64 * scale_r).clamp(0.0, 255.0) as u8;
        result[i * 3 + 1] = (pixels[i * 3 + 1] as f64 * scale_g).clamp(0.0, 255.0) as u8;
        result[i * 3 + 2] = (pixels[i * 3 + 2] as f64 * scale_b).clamp(0.0, 255.0) as u8;
    }

    Ok(result)
}

#[pyfunction]
fn apply_gamma(pixels: Vec<u8>, gamma: f64) -> PyResult<Vec<u8>> {
    if gamma <= 0.0 {
        return Err(pyo3::exceptions::PyValueError::new_err("gamma must be positive"));
    }

    let inv_gamma = 1.0 / gamma;
    let mut lut = [0u8; 256];
    for i in 0..256 {
        lut[i] = ((i as f64 / 255.0).powf(inv_gamma) * 255.0).clamp(0.0, 255.0) as u8;
    }

    let result: Vec<u8> = pixels.iter().map(|&p| lut[p as usize]).collect();
    Ok(result)
}

#[pyfunction]
fn sharpen_unsharp_mask(pixels: Vec<u8>, width: u32, height: u32, strength: f64) -> PyResult<Vec<u8>> {
    let w = width as usize;
    let h = height as usize;
    let total = w * h;
    if pixels.len() < total * 3 {
        return Err(pyo3::exceptions::PyValueError::new_err("pixel buffer too small"));
    }

    let kernel_size = 5usize;
    let half = kernel_size / 2;
    let sigma = 1.0f64;
    let mut kernel = vec![0.0f64; kernel_size * kernel_size];
    let mut ksum = 0.0f64;
    for ky in 0..kernel_size {
        for kx in 0..kernel_size {
            let dy = ky as f64 - half as f64;
            let dx = kx as f64 - half as f64;
            let v = (-(dx * dx + dy * dy) / (2.0 * sigma * sigma)).exp();
            kernel[ky * kernel_size + kx] = v;
            ksum += v;
        }
    }
    for k in kernel.iter_mut() {
        *k /= ksum;
    }

    let mut blurred = vec![0u8; pixels.len()];
    for c in 0..3 {
        for y in 0..h {
            for x in 0..w {
                let mut sum = 0.0f64;
                for ky in 0..kernel_size {
                    for kx in 0..kernel_size {
                        let sy = (y as isize + ky as isize - half as isize).clamp(0, h as isize - 1) as usize;
                        let sx = (x as isize + kx as isize - half as isize).clamp(0, w as isize - 1) as usize;
                        sum += pixels[(sy * w + sx) * 3 + c] as f64 * kernel[ky * kernel_size + kx];
                    }
                }
                blurred[(y * w + x) * 3 + c] = sum.clamp(0.0, 255.0) as u8;
            }
        }
    }

    let mut result = vec![0u8; pixels.len()];
    for i in 0..pixels.len() {
        let sharp = pixels[i] as f64 + strength * (pixels[i] as f64 - blurred[i] as f64);
        result[i] = sharp.clamp(0.0, 255.0) as u8;
    }

    Ok(result)
}

fn rgb_to_lab(r: f64, g: f64, b: f64) -> (f64, f64, f64) {
    let r = if r > 0.04045 { ((r + 0.055) / 1.055).powf(2.4) } else { r / 12.92 };
    let g = if g > 0.04045 { ((g + 0.055) / 1.055).powf(2.4) } else { g / 12.92 };
    let b = if b > 0.04045 { ((b + 0.055) / 1.055).powf(2.4) } else { b / 12.92 };

    let x = (r * 0.4124564 + g * 0.3575761 + b * 0.1804375) / 0.95047;
    let y = r * 0.2126729 + g * 0.7151522 + b * 0.0721750;
    let z = (r * 0.0193339 + g * 0.1191920 + b * 0.9503041) / 1.08883;

    let x = if x > 0.008856 { x.cbrt() } else { 7.787 * x + 16.0 / 116.0 };
    let y_f = if y > 0.008856 { y.cbrt() } else { 7.787 * y + 16.0 / 116.0 };
    let z = if z > 0.008856 { z.cbrt() } else { 7.787 * z + 16.0 / 116.0 };

    let l = 116.0 * y_f - 16.0;
    let a = 500.0 * (x - y_f);
    let bv = 200.0 * (y_f - z);

    (l, a, bv)
}

fn lab_to_rgb(l: f64, a: f64, b: f64) -> (f64, f64, f64) {
    let y = (l + 16.0) / 116.0;
    let x = a / 500.0 + y;
    let z = y - b / 200.0;

    let x = if x.powi(3) > 0.008856 { x.powi(3) } else { (x - 16.0 / 116.0) / 7.787 };
    let y = if y.powi(3) > 0.008856 { y.powi(3) } else { (y - 16.0 / 116.0) / 7.787 };
    let z = if z.powi(3) > 0.008856 { z.powi(3) } else { (z - 16.0 / 116.0) / 7.787 };

    let x = x * 0.95047;
    let z = z * 1.08883;

    let r = x * 3.2404542 + y * -1.5371385 + z * -0.4985314;
    let g = x * -0.9692660 + y * 1.8760108 + z * 0.0415560;
    let bv = x * 0.0556434 + y * -0.2040259 + z * 1.0572252;

    let r = if r > 0.0031308 { 1.055 * r.powf(1.0 / 2.4) - 0.055 } else { 12.92 * r };
    let g = if g > 0.0031308 { 1.055 * g.powf(1.0 / 2.4) - 0.055 } else { 12.92 * g };
    let bv = if bv > 0.0031308 { 1.055 * bv.powf(1.0 / 2.4) - 0.055 } else { 12.92 * bv };

    (r.clamp(0.0, 1.0), g.clamp(0.0, 1.0), bv.clamp(0.0, 1.0))
}

#[pymodule]
fn snapfix_rs(m: &Bound<'_, PyModule>) -> PyResult<()> {
    m.add_function(wrap_pyfunction!(apply_clahe, m)?)?;
    m.add_function(wrap_pyfunction!(white_balance_gray_world, m)?)?;
    m.add_function(wrap_pyfunction!(apply_gamma, m)?)?;
    m.add_function(wrap_pyfunction!(sharpen_unsharp_mask, m)?)?;
    Ok(())
}
