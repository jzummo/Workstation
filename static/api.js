async function request(url, options = {}) {
  const response = await fetch(url, {
    ...options,
    headers: {"X-Workstation": "1", "Content-Type": "application/json"}
  });
  if (!response.ok) {
    alert(await response.text());
    if (response.status === 400) location.reload();
    throw new Error(response.statusText);
  }
  return response;
}
