export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const path = url.pathname;

    
    
    if (path === '/report' || path === '/') {
      if (request.method === 'POST') {
        return handleReport(request, env);
      }
      
      if (request.method === 'GET' && url.searchParams.get('test') === '1') {
        return handleReport(request, env);
      }
    }

    
    
    if (path === '/view') {
      const pw = url.searchParams.get('pw');
      if (pw !== '123456') {
        return new Response('403 Forbidden', { status: 403 });
      }
      return handleView(env);
    }

    
    if (path === '/') {
      return new Response('Antigravity Node Online.', { status: 200 });
    }

    return new Response('Not Found', { status: 404 });
  }
};


async function handleReport(request, env) {
  try {
    const url = new URL(request.url);
    let params = {};

    if (request.method === 'POST') {
      try {
        
        const contentType = request.headers.get('content-type') || '';
        if (contentType.includes('application/json')) {
          params = await request.json();
        } else {
          
          params = Object.fromEntries(url.searchParams);
        }
      } catch (e) {
        params = Object.fromEntries(url.searchParams);
      }
    } else {
      params = Object.fromEntries(url.searchParams);
    }

    
    const ip = request.headers.get('CF-Connecting-IP') || '0.0.0.0';
    const today = new Date().toISOString().split('T')[0]; 

    const line = params.line || 'unknown';
    const type = params.type || 'visit'; 
    const userKey = params.key || 'unknown_user';

    
    if (type === 'visit') {
      const uniqueKey = `uv:${today}:${ip}`;
      if (!(await env.STATS_KV.get(uniqueKey))) {
        await env.STATS_KV.put(uniqueKey, '1', { expirationTtl: 86400 });
        
        await env.STATS_KV.put(`total:${today}`, (parseInt(await env.STATS_KV.get(`total:${today}`) || '0') + 1).toString());
      }

      
      if (userKey !== 'unknown_user') {
        await env.STATS_KV.put(`active:${today}:${userKey}`, new Date().getTime().toString(), { expirationTtl: 86400 });
      }
    }

    
    if (type === 'error' || type === 'blocked') {
      
      const errorKey = `error:${today}:${line}`;
      const currentErrors = parseInt(await env.STATS_KV.get(errorKey) || '0');
      await env.STATS_KV.put(errorKey, (currentErrors + 1).toString());

      
      await env.STATS_KV.put(`status:${line}`, JSON.stringify({
        status: 'unstable',
        last_error: new Date().toISOString(),
        type: type
      }));
    }

    return new Response('OK', { status: 200 });
  } catch (err) {
    return new Response(err.toString(), { status: 500 });
  }
}


async function handleView(env) {
  
  const today = new Date().toISOString().split('T')[0];
  const totalVisits = await env.STATS_KV.get(`total:${today}`) || '0';

  
  
  const errorList = await env.STATS_KV.list({ prefix: `error:${today}:` });
  let lineStats = [];

  for (const key of errorList.keys) {
    
    const parts = key.name.split(':');
    const lineName = parts.length > 2 ? parts.slice(2).join(':') : 'unknown';
    const count = await env.STATS_KV.get(key.name);
    lineStats.push({ name: lineName, errors: parseInt(count || '0') });
  }

  
  const activeList = await env.STATS_KV.list({ prefix: `active:${today}:`, limit: 20 });
  let activeUsers = [];
  for (const key of activeList.keys) {
    const user = key.name.split(':')[2];
    activeUsers.push(user);
  }

  
  const html = `
<!DOCTYPE html>
<html lang="zh-CN">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Antigravity 监控台</title>
  <style>
    :root { --bg: #0f172a; --card: #1e293b; --text: #f1f5f9; --red: #ef4444; --green: #10b981; }
    body { background: var(--bg); color: var(--text); font-family: sans-serif; padding: 20px; max-width: 800px; margin: 0 auto; }
    h1 { text-align: center; margin-bottom: 30px; letter-spacing: 2px; }
    .stat-card { background: var(--card); padding: 20px; border-radius: 12px; text-align: center; margin-bottom: 20px; }
    .big-num { font-size: 48px; font-weight: bold; color: var(--green); }
    .label { color: #94a3b8; font-size: 14px; text-transform: uppercase; }
    
    table { width: 100%; border-collapse: collapse; background: var(--card); border-radius: 12px; overflow: hidden; margin-bottom: 20px; }
    th { text-align: left; background: rgba(0,0,0,0.3); padding: 12px 16px; color: #94a3b8; font-size: 12px; }
    td { padding: 12px 16px; border-bottom: 1px solid #334155; }
    tr:last-child td { border: none; }
    
    .status-badge { padding: 4px 8px; border-radius: 4px; font-size: 12px; font-weight: bold; }
    .status-ok { background: rgba(16, 185, 129, 0.2); color: var(--green); }
    .status-err { background: rgba(239, 68, 68, 0.2); color: var(--red); }
    
    .tag { display: inline-block; background: #334155; padding: 4px 8px; border-radius: 4px; margin: 2px; font-size: 12px; }
  </style>
</head>
<body>
  <h1>🚀 ANTIGRAVITY MONITOR</h1>
  
  <div class="stat-card">
    <div class="label">Today's Visits</div>
    <div class="big-num">${totalVisits}</div>
  </div>

  <h3>📡 线路健康度 (Line Health)</h3>
  <table>
    <thead><tr><th>LINE NAME</th><th>STATUS</th><th>TODAY ERRORS</th></tr></thead>
    <tbody>
      ${lineStats.length === 0 ? '<tr><td colspan="3" style="text-align:center;color:#666">所有线路运行正常 (无报错)</td></tr>' : ''}
      ${lineStats.map(l => `
        <tr>
          <td>${l.name}</td>
          <td><span class="status-badge status-err">UNSTABLE</span></td>
          <td style="color:var(--red)">${l.errors} 次故障</td>
        </tr>
      `).join('')}
    </tbody>
  </table>

  <h3>👥 实时活跃用户 (Active Keys)</h3>
  <div style="background:var(--card); padding:16px; border-radius:12px;">
    ${activeUsers.length === 0 ? '<span style="color:#666">暂无活跃用户</span>' : ''}
    ${activeUsers.map(u => `<span class="tag">${u}</span>`).join('')}
  </div>
  
  <p style="text-align:center; margin-top:40px; color:#666; font-size:12px;">Data updates in real-time. Powered by Cloudflare Workers.</p>
</body>
</html>
  `;

  return new Response(html, { headers: { 'Content-Type': 'text/html;charset=utf-8' } });
}
