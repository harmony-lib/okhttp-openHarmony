export function tagMap(): Map<Function, any>{
  const tags = new Map<Function, any>();
  tags.set(Object, 'test-tag');
  return tags;
}