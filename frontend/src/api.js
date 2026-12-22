// Where the API is. Empty means the same site as the page (the EC2 server, or Vite's proxy on the laptop).
// The copy hosted on AWS Amplify is built with VITE_API_URL set to the API Gateway address.
export const API = import.meta.env.VITE_API_URL ?? ''
