import { Option } from '../../generated/api';

/**
 * The options in the order the screen shows them: the recommended option first, then the others in the order the API serves
 * them, with the leave-as-is option last unless it is the recommended one. It is a stable partition into those three groups,
 * never a sort by any value, and it leaves the given list as it is.
 */
export function orderedOptions(options: readonly Option[]): Option[] {
  const recommended = options.filter((option) => option.labels.includes('recommended'));
  const leftAsIs = options.filter((option) => !option.labels.includes('recommended') && option.labels.includes('leave-as-is'));
  const others = options.filter((option) => !option.labels.includes('recommended') && !option.labels.includes('leave-as-is'));
  return [...recommended, ...others, ...leftAsIs];
}
